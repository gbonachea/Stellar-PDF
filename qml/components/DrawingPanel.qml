import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: root
    color: "#252525"
    border.color: "#484848"
    signal closeRequested()

    ScrollView {
        anchors.fill: parent
        anchors.margins: 12
        contentWidth: availableWidth
        clip: true

        ColumnLayout {
            width: root.width - 24
            spacing: 10
            RowLayout {
                Layout.fillWidth: true
                Label { text: "Dibujo"; color: "#FFFFFF"; font.bold: true; Layout.fillWidth: true }
                FlatButton {
                    toolTip: "Cerrar herramientas de dibujo"
                    icon.source: "qrc:/assets/icons/close.svg"
                    onClicked: root.closeRequested()
                }
            }
            Label { text: "Herramienta"; color: "#C8C8C8"; font.pixelSize: 12 }
            Repeater {
                model: [
                    { label: "Pluma / Lápiz", value: 0 },
                    { label: "Marcador", value: 1 },
                    { label: "Borrador", value: 2 }
                ]
                delegate: Button {
                    id: toolButton
                    required property var modelData
                    Layout.fillWidth: true
                    text: modelData.label
                    checkable: true
                    checked: annotations.drawingTool === modelData.value
                    onClicked: {
                        annotations.drawingTool = modelData.value
                        if (modelData.value === 0)
                            annotations.drawingWidth = 2
                        else if (modelData.value === 1)
                            annotations.drawingWidth = 12
                    }
                    contentItem: Text {
                        text: toolButton.text
                        color: "#FFFFFF"
                        verticalAlignment: Text.AlignVCenter
                        leftPadding: 10
                    }
                    background: Rectangle {
                        radius: 4
                        color: toolButton.checked ? "#405675" : (toolButton.hovered ? "#454545" : "#333333")
                        border.color: toolButton.checked ? "#79A9FF" : "#555555"
                    }
                }
            }
            Label { text: "Color"; color: "#C8C8C8"; font.pixelSize: 12; Layout.topMargin: 4 }
            GridLayout {
                Layout.fillWidth: true
                columns: 5
                rowSpacing: 6
                columnSpacing: 6
                Repeater {
                    model: ["#e53935", "#ff9800", "#fdd835", "#43a047", "#1e88e5",
                            "#8e24aa", "#111111", "#ffffff", "#795548", "#00acc1"]
                    delegate: Rectangle {
                        id: swatch
                        required property string modelData
                        Layout.preferredWidth: 27
                        Layout.preferredHeight: 27
                        color: modelData
                        radius: 13
                        border.width: annotations.drawingColor.toString().toLowerCase() === modelData ? 3 : 1
                        border.color: border.width === 3 ? "#79A9FF" : "#888888"
                        Accessible.role: Accessible.Button
                        Accessible.name: "Color " + modelData
                        MouseArea {
                            anchors.fill: parent
                            onClicked: annotations.drawingColor = swatch.modelData
                        }
                    }
                }
            }
            Label { text: "Grosor"; color: "#C8C8C8"; font.pixelSize: 12; Layout.topMargin: 4 }
            SpinBox {
                Layout.fillWidth: true
                from: 1
                to: 40
                editable: true
                value: annotations.drawingWidth
                onValueModified: annotations.drawingWidth = value
            }
            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: "#4C4C4C"; Layout.topMargin: 4 }
            Label { text: "Fuente del texto"; color: "#C8C8C8"; font.pixelSize: 12 }
            ComboBox {
                Layout.fillWidth: true
                model: annotations.fontFamilies
                currentIndex: Math.max(0, model.indexOf(annotations.fontFamily))
                onActivated: annotations.fontFamily = currentText
            }
            Label { text: "Tamaño de texto"; color: "#C8C8C8"; font.pixelSize: 12 }
            SpinBox {
                Layout.fillWidth: true
                from: 6
                to: 72
                editable: true
                value: annotations.fontSize
                onValueModified: annotations.fontSize = value
            }
            Label {
                Layout.fillWidth: true
                text: "El borrador elimina trazos creados en esta sesión."
                color: "#A0A0A0"
                font.pixelSize: 11
                wrapMode: Text.WordWrap
            }
        }
    }
}
