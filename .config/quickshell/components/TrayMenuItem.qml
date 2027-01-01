import QtQuick
import Quickshell
import qs.theme

Rectangle {
    id: row
    required property var entry
    required property bool selected
    signal hovered()
    signal activated()

    readonly property bool separator: !entry || entry.isSeparator
    readonly property bool radio: !separator && entry.buttonType === QsMenuButtonType.RadioButton
    readonly property bool checkbox: !separator && entry.buttonType === QsMenuButtonType.CheckBox
    readonly property var parts: separator ? [] : entry.text.split("\t")
    enabled: !separator && entry.enabled
    height: separator ? 9 : 34
    radius: 8
    color: selected && enabled ? "#30a3bce5" : "transparent"
    opacity: separator || enabled ? 1 : 0.4

    Rectangle {
        visible: row.separator
        anchors.centerIn: parent
        width: parent.width - 16
        height: 1
        color: "#30ffffff"
    }

    // check state and application icon
    Rectangle {
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        visible: row.checkbox || row.radio
        width: 14
        height: 14
        radius: row.radio ? 7 : 3
        color: "transparent"
        border.color: Theme.glacier
        Rectangle {
            anchors.centerIn: parent
            visible: parent.visible && row.entry.checkState !== Qt.Unchecked
            width: 8
            height: row.entry?.checkState === Qt.PartiallyChecked ? 2 : 8
            radius: row.radio ? 4 : 1
            color: Theme.glacier
        }
    }
    Image {
        x: row.checkbox || row.radio ? 32 : 8
        anchors.verticalCenter: parent.verticalCenter
        source: row.separator ? "" : row.entry.icon
        width: 18
        height: width
        fillMode: Image.PreserveAspectFit
    }
    Label {
        anchors.verticalCenter: parent.verticalCenter
        x: (row.checkbox || row.radio) && row.entry.icon ? 58 : 34
        width: parent.width - x - hint.width - 22
        text: (row.parts[0] ?? "").replace(/&&|&(?=.)/g, match => match === "&&" ? "&" : "")
        color: row.selected ? Theme.glacier : Theme.ink
    }
    Label {
        id: hint
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, row.width * 0.35)
        text: !row.separator && row.entry.hasChildren ? "›" : row.parts[1] ?? ""
        opacity: 0.7
    }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onPositionChanged: row.hovered()
        onClicked: row.activated()
    }
}
