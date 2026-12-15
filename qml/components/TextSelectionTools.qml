import QtQuick
import QtQuick.Controls
import QtQuick.Shapes

Item {
    id: root
    objectName: "textSelectionTools-" + page
    required property int page
    required property real renderScale
    required property var pdfSelection
    property string wordText: ""
    property var wordBounds: []
    readonly property string selectedText: wordText.length ? wordText : pdfSelection.text
    signal activated()
    signal findRequested(string text)
    onPageChanged: clearWord()

    function clearWord() {
        wordText = ""
        wordBounds = []
    }
    function copyToClipboard() {
        if (wordText.length)
            controller.copyText(wordText)
        else if (pdfSelection.text.length)
            pdfSelection.copyToClipboard()
    }
    function selectAll() {
        clearWord()
        pdfSelection.selectAll()
        activated()
    }
    function selectWord(position) {
        if (renderScale <= 0)
            return
        const result = controller.wordAt(page, position.x / renderScale, position.y / renderScale)
        pdfSelection.clear()
        wordText = result.text || ""
        wordBounds = result.bounds || []
        if (wordText.length)
            forceActiveFocus()
        activated()
    }

    Shape {
        anchors.fill: parent
        visible: root.wordText.length > 0
        ShapePath {
            strokeWidth: -1
            fillColor: "#805a9cf5"
            scale: Qt.size(root.renderScale, root.renderScale)
            PathMultiline { paths: root.wordBounds }
        }
    }
    TapHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.Stylus
        acceptedButtons: Qt.LeftButton
        enabled: root.enabled
        onPressedChanged: if (pressed) {
            root.clearWord()
            root.activated()
        }
        onDoubleTapped: function(eventPoint) { root.selectWord(eventPoint.position) }
    }
    TapHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.Stylus
        acceptedButtons: Qt.RightButton
        enabled: root.enabled
        onTapped: function(eventPoint) {
            root.activated()
            contextMenu.popup(eventPoint.position.x, eventPoint.position.y)
        }
    }
    Menu {
        id: contextMenu
        objectName: "textSelectionMenu"
        parent: root
        width: 220
        padding: 5
        background: Rectangle { color: "#303030"; border.color: "#555555"; radius: 6 }
        DarkMenuItem {
            text: "Copiar"
            enabled: root.selectedText.length > 0
            onTriggered: root.copyToClipboard()
        }
        DarkMenuItem {
            text: "Buscar en Internet"
            enabled: root.selectedText.trim().length > 0
            onTriggered: Qt.openUrlExternally("https://www.google.com/search?q=" +
                                              encodeURIComponent(root.selectedText.trim()))
        }
        DarkMenuItem {
            text: "Buscar en el documento"
            enabled: root.selectedText.trim().length > 0
            onTriggered: root.findRequested(root.selectedText.trim())
        }
        MenuSeparator { contentItem: Rectangle { implicitHeight: 1; color: "#555555" } }
        DarkMenuItem {
            text: "Seleccionar toda la página"
            onTriggered: root.selectAll()
        }
    }
}
