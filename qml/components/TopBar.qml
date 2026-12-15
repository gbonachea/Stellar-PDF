import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQml.Models

/**
 * Barra de herramientas superior, inspirada en el visor PDF de Chromium.
 */
Rectangle {
    id: bar

    property string documentName: ""
    property int currentPage: 0          // base 0
    property int pageCount: 0
    property real zoomPercent: 100
    property var recentFiles: []
    property int annotationTool: 0
    property bool canUndoAnnotation: false
    property bool canRedoAnnotation: false
    property bool annotationsDirty: false
    property bool twoPageMode: false
    property bool compact: width < 1000

    signal toggleSidebar()
    signal openClicked()
    signal previousPage()
    signal nextPage()
    signal pageEntered(int page)         // base 0
    signal zoomIn()
    signal zoomOut()
    signal zoomPercentEntered(real percent)
    signal fitWidth()
    signal fitPage()
    signal rotate()
    signal searchClicked()
    signal printClicked()
    signal saveClicked()
    signal openRecentRequested(string path)
    signal aboutRequested()
    signal annotationToolRequested(int tool)
    signal undoAnnotation()
    signal redoAnnotation()
    signal toggleTwoPageMode()
    signal presentationRequested()
    signal propertiesRequested()

    color: "#3B3B3B"
    height: 50

    Menu {
        id: optionsMenu
        objectName: "optionsMenu"
        parent: bar
        x: Math.max(0, bar.width - width - 6)
        y: bar.height
        width: 240
        padding: 5
        cascade: true
        delegate: DarkMenuItem { }
        background: Rectangle {
            color: "#303030"
            border.color: "#555555"
            radius: 6
        }

        DarkMenuItem { text: "Abrir…"; onTriggered: bar.openClicked() }
        DarkMenuItem { text: "Guardar copia…"; onTriggered: bar.saveClicked() }
        DarkMenuItem { text: "Imprimir…"; onTriggered: bar.printClicked() }
        DarkMenuItem { text: "Buscar…"; onTriggered: bar.searchClicked() }
        DarkMenuItem { text: "Girar documento"; onTriggered: bar.rotate() }
        DarkMenuItem {
            text: bar.twoPageMode ? "✓  Visualizar en dos páginas" : "Visualizar en dos páginas"
            enabled: bar.pageCount > 0
            onTriggered: bar.toggleTwoPageMode()
        }
        DarkMenuItem {
            text: "Presentación"
            enabled: bar.pageCount > 0
            onTriggered: bar.presentationRequested()
        }
        DarkMenuItem {
            text: "Propiedades del documento"
            enabled: bar.pageCount > 0
            onTriggered: bar.propertiesRequested()
        }
        MenuSeparator {
            contentItem: Rectangle { implicitHeight: 1; color: "#555555" }
        }
        Menu {
            id: recentMenu
            objectName: "recentMenu"
            title: "Archivos recientes"
            width: 260
            padding: 5
            cascade: true
            delegate: DarkMenuItem { }
            background: Rectangle {
                color: "#303030"
                border.color: "#555555"
                radius: 6
            }

            Instantiator {
                model: Math.min(7, bar.recentFiles.length)
                delegate: DarkMenuItem {
                    required property int index
                    readonly property string filePath: index < bar.recentFiles.length
                                                       ? String(bar.recentFiles[index]) : ""
                    text: {
                        const parts = filePath.split("/")
                        return parts.length ? parts[parts.length - 1] : filePath
                    }
                    onTriggered: bar.openRecentRequested(filePath)
                }
                onObjectAdded: function(index, object) { recentMenu.insertItem(index, object) }
                onObjectRemoved: function(index, object) { recentMenu.removeItem(object) }
            }
            DarkMenuItem {
                text: "No hay archivos recientes"
                visible: bar.recentFiles.length === 0
                enabled: false
            }
        }

        MenuSeparator {
            contentItem: Rectangle { implicitHeight: 1; color: "#555555" }
        }
        DarkMenuItem { text: "Acerca de Stellar PDF…"; onTriggered: bar.aboutRequested() }
    }

    RowLayout {
        anchors.left: parent.left
        anchors.leftMargin: 6
        anchors.right: centerControls.left
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        FlatButton {
            toolTip: "Mostrar u ocultar panel lateral"
            icon.source: "qrc:/assets/icons/panel.png"
            onClicked: bar.toggleSidebar()
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 24
            Layout.leftMargin: 5
            Layout.rightMargin: 5
            color: "#555555"
        }

        FlatButton {
            toolTip: "Abrir documento (Ctrl+O)"
            icon.source: "qrc:/assets/icons/open.png"
            icon.color: "transparent"
            onClicked: bar.openClicked()
        }

        Text {
            Layout.fillWidth: true
            Layout.maximumWidth: 240
            Layout.leftMargin: 8
            text: (bar.annotationsDirty ? "● " : "") + (bar.documentName || "Sin documento")
            color: bar.documentName ? "#E8EAED" : "#9A9A9A"
            font.pixelSize: 13
            elide: Text.ElideRight
        }

    }

    RowLayout {
        id: centerControls
        anchors.centerIn: parent
        spacing: 1

        FlatButton {
            toolTip: "Página anterior"
            icon.source: "qrc:/assets/icons/back.png"
            icon.color: "transparent"
            enabled: bar.pageCount > 0
            onClicked: bar.previousPage()
        }

        TextField {
            id: pageField
            Layout.preferredWidth: 44
            Layout.preferredHeight: 26
            Layout.alignment: Qt.AlignVCenter
            text: String(bar.currentPage + 1)
            horizontalAlignment: TextInput.AlignHCenter
            verticalAlignment: TextInput.AlignVCenter
            color: "#E8EAED"
            font.pixelSize: 12
            padding: 2
            selectByMouse: true
            validator: IntValidator {
                bottom: 1
                top: Math.max(1, bar.pageCount)
            }
            background: Rectangle {
                color: "#2B2B2B"
                border.color: pageField.activeFocus ? "#79A9FF" : "#555555"
                radius: 3
            }
            onAccepted: commit()
            onActiveFocusChanged: if (!activeFocus && text !== String(bar.currentPage + 1)) commit()

            function commit() {
                const value = parseInt(text, 10)
                if (!isNaN(value) && value >= 1 && value <= Math.max(1, bar.pageCount))
                    bar.pageEntered(value - 1)
                text = Qt.binding(function() { return String(bar.currentPage + 1) })
                focus = false
            }
        }

        Text {
            Layout.preferredWidth: 42
            text: "/ " + bar.pageCount
            color: "#B0B0B0"
            font.pixelSize: 12
        }

        FlatButton {
            toolTip: "Página siguiente"
            icon.source: "qrc:/assets/icons/forward.png"
            icon.color: "transparent"
            enabled: bar.pageCount > 0
            onClicked: bar.nextPage()
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 22
            Layout.leftMargin: 5
            Layout.rightMargin: 5
            color: "#555555"
        }

        ZoomControls {
            percent: bar.zoomPercent
            onZoomIn: bar.zoomIn()
            onZoomOut: bar.zoomOut()
            onZoomPercentEntered: function(value) { bar.zoomPercentEntered(value) }
            onFitWidth: bar.fitWidth()
            onFitPage: bar.fitPage()
        }

        FlatButton {
            toolTip: bar.annotationTool === 1 ? "Salir del modo dibujo" : "Dibujar"
            icon.source: "qrc:/assets/icons/draw.svg"
            enabled: bar.pageCount > 0
            activeTool: bar.annotationTool === 1
            onClicked: bar.annotationToolRequested(activeTool ? 0 : 1)
        }

        FlatButton {
            toolTip: bar.annotationTool === 2 ? "Salir del modo texto" : "Añadir texto"
            icon.source: "qrc:/assets/icons/text.svg"
            enabled: bar.pageCount > 0
            activeTool: bar.annotationTool === 2
            onClicked: bar.annotationToolRequested(activeTool ? 0 : 2)
        }

        FlatButton {
            toolTip: "Deshacer (Ctrl+Z)"
            icon.source: "qrc:/assets/icons/undo.svg"
            enabled: bar.canUndoAnnotation
            onClicked: bar.undoAnnotation()
        }

        FlatButton {
            toolTip: "Rehacer (Ctrl+Shift+Z)"
            icon.source: "qrc:/assets/icons/redo.svg"
            enabled: bar.canRedoAnnotation
            onClicked: bar.redoAnnotation()
        }
    }

    RowLayout {
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        FlatButton {
            toolTip: "Girar documento"
            visible: !bar.compact
            icon.source: "qrc:/assets/icons/girar.png"
            onClicked: bar.rotate()
        }

        FlatButton {
            toolTip: "Buscar (Ctrl+F)"
            visible: !bar.compact
            icon.source: "qrc:/assets/icons/buscar.png"
            icon.color: "transparent"
            onClicked: bar.searchClicked()
        }

        FlatButton {
            toolTip: "Imprimir (Ctrl+P)"
            visible: !bar.compact
            icon.source: "qrc:/assets/icons/imprimir.png"
            icon.color: "transparent"
            onClicked: bar.printClicked()
        }

        FlatButton {
            toolTip: "Guardar una copia (Ctrl+S)"
            visible: !bar.compact
            icon.source: "qrc:/assets/icons/guardar.png"
            onClicked: bar.saveClicked()
        }

        FlatButton {
            objectName: "moreOptionsButton"
            toolTip: "Más opciones"
            icon.source: "qrc:/assets/icons/ajustes.png"
            onClicked: optionsMenu.open()
        }
    }
}
