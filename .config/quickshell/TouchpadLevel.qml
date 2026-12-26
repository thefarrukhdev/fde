import QtQuick

// Vertical slider: number, slim track, icon (used by TouchpadMap.qml).
Item {
    id: level

    property real value: 0        // 0..1
    property bool off: false      // muted
    property string glyph: ""

    Text {
        id: number
        anchors { top: parent.top; topMargin: 8; horizontalCenter: parent.horizontalCenter }
        text: Math.round(level.value * 100)
        color: level.off ? Theme.textFaint : Theme.text
        font { family: Theme.fontFamily; pixelSize: 14; weight: Font.Bold }
    }
    Rectangle {
        anchors {
            top: number.bottom; topMargin: 10
            bottom: icon.top; bottomMargin: 10
            horizontalCenter: parent.horizontalCenter
        }
        width: 6
        radius: 3
        color: Theme.border

        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: parent.height * Math.max(0, Math.min(1, level.value))
            radius: 3
            color: level.off ? Theme.textFaint : Theme.accentSolid
            Behavior on height { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
        }
    }
    Text {
        id: icon
        anchors { bottom: parent.bottom; bottomMargin: 6; horizontalCenter: parent.horizontalCenter }
        text: level.glyph
        color: level.off ? Theme.textFaint : Theme.text
        font { family: Theme.iconFont; pixelSize: 22 }
    }
}
