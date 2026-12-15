import QtQuick
import QtQuick.Controls

MenuItem {
    id: control

    implicitHeight: 34
    hoverEnabled: true
    leftPadding: 14
    rightPadding: control.subMenu ? 28 : 14

    arrow: Text {
        x: control.width - width - 12
        y: (control.height - height) / 2
        text: "▸"
        color: "#E8EAED"
        visible: control.subMenu !== null
    }

    contentItem: Text {
        text: control.text
        color: control.enabled ? "#E8EAED" : "#909090"
        font: control.font
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    background: Rectangle {
        color: control.highlighted && control.enabled ? "#484848" : "transparent"
        radius: 4
    }
}
