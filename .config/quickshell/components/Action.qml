import QtQuick
import qs.theme

Rectangle {
    id: root
    property alias text: caption.text
    property alias font: caption.font
    property string icon: ""
    property alias iconSize: glyph.size
    property alias ink: glyph.color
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
    Icon {
        id: glyph
        anchors.centerIn: parent
        icon: root.icon
        visible: icon !== ""
    }
    Label {
        id: caption
        anchors.centerIn: parent
        visible: root.icon === ""
    }
    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }
    TapHandler {
        onTapped: root.clicked()
    }
}
