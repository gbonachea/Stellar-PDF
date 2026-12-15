import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

/**
 * Campo de búsqueda flotante sobre la barra superior.
 */
Rectangle {
    id: root

    property alias text: field.text
    property alias fieldActive: field.activeFocus
    property int matchCount: 0
    property int currentMatch: -1

    signal next()
    signal previous()
    signal closed()

    color: "#323232"
    radius: 5
    border.color: "#5A5A5A"
    border.width: 1

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 6
        anchors.rightMargin: 4
        spacing: 1

        Image {
            Layout.preferredWidth: 16
            Layout.preferredHeight: 16
            source: "qrc:/assets/icons/buscar.png"
        }

        TextField {
            id: field
            Layout.fillWidth: true
            Layout.preferredHeight: 26
            placeholderText: "Buscar en el documento"
            placeholderTextColor: "#9A9A9A"
            color: "#FFFFFF"
            font.pixelSize: 13
            padding: 2
            selectByMouse: true
            background: Rectangle { color: "transparent" }
            onAccepted: root.next()
            Keys.onEscapePressed: root.closed()
        }

        Text {
            Layout.preferredWidth: 52
            horizontalAlignment: Text.AlignHCenter
            text: root.matchCount > 0 ? (root.currentMatch + 1) + " / " + root.matchCount : "0 / 0"
            color: "#C8C8C8"
            font.pixelSize: 11
        }

        FlatButton {
            toolTip: "Resultado anterior"
            icon.source: "qrc:/assets/icons/up.svg"
            onClicked: root.previous()
        }

        FlatButton {
            toolTip: "Resultado siguiente"
            icon.source: "qrc:/assets/icons/down.svg"
            onClicked: root.next()
        }

        FlatButton {
            toolTip: "Cerrar búsqueda"
            icon.source: "qrc:/assets/icons/close.svg"
            onClicked: root.closed()
        }
    }

    function focusField() {
        field.forceActiveFocus()
        field.selectAll()
    }
}
