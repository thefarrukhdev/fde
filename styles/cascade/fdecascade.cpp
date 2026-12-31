// FDE menu cascade: a thin proxy over the real widget style that makes menu items
// rise and fade in one after another when a menu opens. The motion is Google
// Stitch's "menu-cascade": 200 ms per item, 20 ms apart, 8 px up,
// cubic-bezier(0, 0, 0, 1). Everything else is drawn by the base style, untouched.
//
// Built and selected by scripts/menu-cascade.sh.
#include <QAction>
#include <QEasingCurve>
#include <QEvent>
#include <QMenu>
#include <QPainter>
#include <QPixmap>
#include <QProxyStyle>
#include <QStyleFactory>
#include <QStyleOption>
#include <QStylePlugin>
#include <QVariantAnimation>

#include <algorithm>

namespace {

constexpr int kItemMs = 200;
constexpr int kStaggerMs = 20;
constexpr int kMaxStaggered = 12; // long menus must not take ever longer to settle
constexpr qreal kRisePx = 8.0;

const QString kStyleKey = QStringLiteral("fde-cascade");
const QString kAnimationName = QStringLiteral("fdeCascade");

QVariantAnimation *cascadeOf(const QWidget *menu)
{
    return menu->findChild<QVariantAnimation *>(kAnimationName, Qt::FindDirectChildrenOnly);
}

// Position of the item drawn at `rect`, counting visible actions (separators too).
int indexOf(const QMenu *menu, const QRect &rect)
{
    int index = 0;
    const QList<QAction *> actions = menu->actions();
    for (QAction *action : actions) {
        if (!action->isVisible())
            continue;
        if (menu->actionGeometry(action) == rect)
            return index;
        ++index;
    }
    return 0;
}

class CascadeStyle final : public QProxyStyle
{
public:
    explicit CascadeStyle(const QString &base)
        : QProxyStyle(base)
        , curve(QEasingCurve::BezierSpline)
    {
        curve.addCubicBezierSegment(QPointF(0, 0), QPointF(0, 1), QPointF(1, 1));
    }

    using QProxyStyle::polish;
    using QProxyStyle::unpolish;

    void polish(QWidget *widget) override
    {
        QProxyStyle::polish(widget);
        if (qobject_cast<QMenu *>(widget))
            widget->installEventFilter(this);
    }

    void unpolish(QWidget *widget) override
    {
        if (qobject_cast<QMenu *>(widget))
            widget->removeEventFilter(this);
        QProxyStyle::unpolish(widget);
    }

    bool eventFilter(QObject *watched, QEvent *event) override
    {
        if (auto *menu = qobject_cast<QMenu *>(watched)) {
            if (event->type() == QEvent::Show) {
                start(menu);
            } else if (event->type() == QEvent::Hide) {
                if (QVariantAnimation *animation = cascadeOf(menu))
                    animation->stop();
            }
        }
        return QProxyStyle::eventFilter(watched, event);
    }

    void drawControl(ControlElement element, const QStyleOption *option, QPainter *painter,
                     const QWidget *widget) const override
    {
        const QMenu *menu = element == CE_MenuItem ? qobject_cast<const QMenu *>(widget) : nullptr;
        const QVariantAnimation *animation = menu ? cascadeOf(menu) : nullptr;
        if (!animation || animation->state() == QAbstractAnimation::Stopped) {
            QProxyStyle::drawControl(element, option, painter, widget);
            return;
        }

        const int delay = kStaggerMs * std::min(indexOf(menu, option->rect), kMaxStaggered);
        const qreal linear = std::clamp((animation->currentTime() - delay) / qreal(kItemMs), 0.0, 1.0);
        const qreal shown = curve.valueForProgress(linear);

        // Fade a finished picture of the item: styles such as Kvantum reset the painter's
        // opacity while drawing, so setting it beforehand would have no effect.
        const qreal ratio = painter->device()->devicePixelRatioF();
        QPixmap layer(option->rect.size() * ratio);
        layer.setDevicePixelRatio(ratio);
        layer.fill(Qt::transparent);
        {
            QPainter item(&layer);
            item.setFont(painter->font());
            item.setPen(painter->pen());
            item.setLayoutDirection(painter->layoutDirection());
            item.translate(-option->rect.topLeft());
            QProxyStyle::drawControl(element, option, &item, widget);
        }
        painter->save();
        painter->setClipping(false); // the item starts a little below its own rectangle
        painter->setOpacity(painter->opacity() * shown);
        painter->drawPixmap(QPointF(option->rect.topLeft()) + QPointF(0, (1.0 - shown) * kRisePx), layer);
        painter->restore();
    }

private:
    void start(QMenu *menu)
    {
        // Honour "animations off" (AnimationDurationFactor=0, accessibility settings).
        if (styleHint(SH_Widget_Animation_Duration, nullptr, menu) <= 0)
            return;

        QVariantAnimation *animation = cascadeOf(menu);
        if (!animation) {
            animation = new QVariantAnimation(menu);
            animation->setObjectName(kAnimationName);
            animation->setStartValue(0.0);
            animation->setEndValue(1.0);
            QObject::connect(animation, &QVariantAnimation::valueChanged, menu, qOverload<>(&QWidget::update));
            QObject::connect(animation, &QAbstractAnimation::finished, menu, qOverload<>(&QWidget::update));
        }
        const int last = std::clamp(static_cast<int>(menu->actions().size()) - 1, 0, kMaxStaggered);
        animation->stop();
        animation->setDuration(kItemMs + kStaggerMs * last);
        animation->start();
    }

    QEasingCurve curve;
};

} // namespace

class CascadeStylePlugin final : public QStylePlugin
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QStyleFactoryInterface_iid FILE "fdecascade.json")

public:
    QStyle *create(const QString &key) override
    {
        if (key.compare(kStyleKey, Qt::CaseInsensitive) != 0)
            return nullptr;
        QString base = qEnvironmentVariable("FDE_CASCADE_BASE", QStringLiteral("kvantum"));
        // A missing base must not fall back to "the current style": that would be this one, forever.
        if (base.compare(kStyleKey, Qt::CaseInsensitive) == 0
            || !QStyleFactory::keys().contains(base, Qt::CaseInsensitive))
            base = QStringLiteral("Fusion");
        return new CascadeStyle(base);
    }
};

#include "fdecascade.moc"
