import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

/**
 * Controles de zoom de la barra superior.
 */
RowLayout {
    id: root

    property real percent: 100
    signal zoomIn()
    signal zoomOut()
    signal zoomPercentEntered(real percent)
    signal fitWidth()
    signal fitPage()

    spacing: 1

    FlatButton {
        toolTip: "Reducir zoom"
        Layout.alignment: Qt.AlignVCenter
        icon.source: "qrc:/assets/icons/minus.svg"
        onClicked: root.zoomOut()
    }

    TextField {
        id: percentField
        Layout.preferredWidth: 52
        Layout.preferredHeight: 26
        Layout.alignment: Qt.AlignVCenter
        text: Math.round(root.percent) + "%"
        horizontalAlignment: TextInput.AlignHCenter
        verticalAlignment: TextInput.AlignVCenter
        color: "#E8EAED"
        font.pixelSize: 12
        padding: 2
        selectByMouse: true
        background: Rectangle {
            color: "#2B2B2B"
            border.color: percentField.activeFocus ? "#79A9FF" : "#555555"
            radius: 3
        }
        onAccepted: commit()
        onActiveFocusChanged: if (!activeFocus && text !== Math.round(root.percent) + "%") commit()

        function commit() {
            const value = parseFloat(String(text).replace("%", "").trim())
            if (!isNaN(value) && value > 0)
                root.zoomPercentEntered(value)
            text = Qt.binding(function() { return Math.round(root.percent) + "%" })
            focus = false
        }
    }

    FlatButton {
        toolTip: "Aumentar zoom"
        Layout.alignment: Qt.AlignVCenter
        icon.source: "qrc:/assets/icons/plus.svg"
        onClicked: root.zoomIn()
    }

    Rectangle {
        Layout.preferredWidth: 1
        Layout.preferredHeight: 22
        Layout.leftMargin: 4
        Layout.rightMargin: 4
        color: "#555555"
    }

    FlatButton {
        toolTip: "Ajustar al ancho"
        Layout.alignment: Qt.AlignVCenter
        icon.source: "qrc:/assets/icons/fit_width.svg"
        onClicked: root.fitWidth()
    }

    FlatButton {
        toolTip: "Ajustar a la página"
        Layout.alignment: Qt.AlignVCenter
        icon.source: "qrc:/assets/icons/ajustar.png"
        onClicked: root.fitPage()
    }
}
