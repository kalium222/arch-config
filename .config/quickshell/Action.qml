import QtQuick

Rectangle {
    id: root
    property alias text: caption.text
    property alias font: caption.font
    property alias ink: caption.color
    signal clicked
    implicitWidth: Math.max(40, caption.implicitWidth + 18)
    implicitHeight: 40
    radius: 12
    color: hover.hovered ? "#0fffffff" : "transparent"
    Behavior on color {
        ColorAnimation {
            duration: Theme.hover
        }
    }
    Label {
        id: caption
        anchors.centerIn: parent
        font.family: Theme.symbols
        font.pixelSize: 22
    }
    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }
    TapHandler {
        onTapped: root.clicked()
    }
}
