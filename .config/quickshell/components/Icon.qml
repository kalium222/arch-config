import QtQuick
import qs.theme

Text {
    required property string icon
    property int size: 22
    text: icon
    textFormat: Text.PlainText
    font.family: Theme.symbols
    font.pixelSize: size
    color: Theme.ink
    width: size
    height: size
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}
