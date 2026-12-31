// Opens a menu with the installed style, freezes the cascade at given times and
// reports, per item, how much is painted and where its topmost painted row is.
//   harness -style fde-cascade <png-dir|-> <ms>...
#include <QApplication>
#include <QImage>
#include <QMenu>
#include <QStyle>
#include <QVariantAnimation>

#include <cstdio>
#include <cstdlib>

int main(int argc, char **argv)
{
    QApplication app(argc, argv);
    const QStringList args = app.arguments();
    if (args.size() < 3)
        return 2;
    if (app.style()->name() != QLatin1String("fde-cascade")) {
        std::printf("style=%s\n", qPrintable(app.style()->name()));
        return 3;
    }

    QMenu menu;
    for (const char *label : {"Open in New Tab", "Open in New Window", "Open in Split View", "Open Folder With",
                              "Create New", "Cut", "Copy", "Rename", "Move to Trash", "Properties"})
        menu.addAction(QString::fromLatin1(label));
    menu.popup(QPoint(0, 0));
    app.processEvents();

    auto *animation = menu.findChild<QVariantAnimation *>(QStringLiteral("fdeCascade"));
    if (!animation)
        return 4;
    animation->pause();

    for (int arg = 2; arg < args.size(); ++arg) {
        const int ms = args.at(arg).toInt();
        animation->setCurrentTime(ms);
        const QImage image = menu.grab().toImage().convertToFormat(QImage::Format_ARGB32);
        if (args.at(1) != QLatin1String("-"))
            image.save(QStringLiteral("%1/menu-%2.png").arg(args.at(1)).arg(ms));
        std::printf("%d", ms);
        for (QAction *action : menu.actions()) {
            const QRect box = menu.actionGeometry(action).adjusted(4, 3, -4, -3); // inside the menu frame
            const QRgb background = image.pixel(box.right() - 1, box.top() + 1);
            int painted = 0;
            int top = -1;
            for (int y = box.top(); y <= box.bottom(); ++y) {
                for (int x = box.left(); x <= box.right(); ++x) {
                    if (std::abs(qGray(image.pixel(x, y)) - qGray(background)) > 40) {
                        ++painted;
                        if (top < 0)
                            top = y - box.top();
                    }
                }
            }
            std::printf(" %d:%d", painted, top);
        }
        std::printf("\n");
    }
    return 0;
}
