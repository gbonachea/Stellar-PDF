import QtQuick
import QtQuick.Controls

/**
 * Botón compacto y plano, inspirado en la barra de herramientas de Chromium.
 */
Button {
    id: control

    property string toolTip: ""
    property bool activeTool: false
    implicitWidth: 30
    implicitHeight: 30
    padding: 0
    focusPolicy: Qt.NoFocus
    hoverEnabled: true
    Accessible.name: toolTip

    ToolTip {
        parent: control
        visible: control.hovered && control.toolTip.length > 0
        delay: 400
        text: control.toolTip
        y: control.height + 6
        padding: 8
        contentItem: Text {
            text: control.toolTip
            color: "#FFFFFF"
            font.pixelSize: 12
        }
        background: Rectangle {
            color: "#404040"
            border.color: "#626262"
            radius: 6
        }
    }

    icon.width: 18
    icon.height: 18
    icon.color: control.enabled ? "#E8EAED" : "#7A7A7A"

    contentItem: Item {
        Image {
            anchors.centerIn: parent
            width: control.icon.width
            height: control.icon.height
            source: control.icon.source
            sourceSize.width: 36
            sourceSize.height: 36
            fillMode: Image.PreserveAspectFit
            opacity: control.enabled ? 1.0 : 0.4
        }
    }

    background: Rectangle {
        color: control.down ? "#565656" : (control.activeTool ? "#515D6D" : (control.hovered ? "#4A4A4A" : "transparent"))
        border.color: control.activeTool ? "#79A9FF" : "transparent"
        radius: 4
    }
}
