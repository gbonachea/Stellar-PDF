import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Pdf
import "components"

ApplicationWindow {
    id: root

    visible: true
    title: controller.documentName ? controller.documentName + " — Stellar PDF" : "Stellar PDF"
    color: "#2B2B2B"
    minimumWidth: 720
    minimumHeight: 480
    width: settings.windowWidth
    height: settings.windowHeight

    palette: Palette {
        base: "#2B2B2B"
        window: "#2B2B2B"
        windowText: "#FFFFFF"
        button: "#3B3B3B"
        buttonText: "#E8EAED"
        text: "#FFFFFF"
        dark: "#1E1E1E"
        mid: "#555555"
        light: "#4A4A4A"
        highlight: "#79A9FF"
        highlightedText: "#FFFFFF"
        placeholderText: "#9A9A9A"
    }

    property bool searchVisible: false
    readonly property bool textInputFocused: activeFocusItem !== null &&
                                             activeFocusItem.selectedText !== undefined &&
                                             activeFocusItem.readOnly !== undefined
    property bool presentationMode: false
    property bool presentationWasFullscreen: false
    property bool presentationWasMaximized: false
    property bool presentationHadTwoPages: false
    property int presentationZoomMode: 0
    property real presentationScale: 1

    Component.onCompleted: {
        if (settings.windowX >= 0 && settings.windowY >= 0 && !settings.windowMaximized) {
            root.x = settings.windowX
            root.y = settings.windowY
        }
        if (settings.windowMaximized)
            root.showMaximized()
        controller.registerDocument(pdfDocument)
    }

    onClosing: function(closeEvent) {
        if (!controller.confirmDiscard()) {
            closeEvent.accepted = false
            return
        }
        if (root.visibility !== Window.FullScreen) {
            settings.windowX = root.x
            settings.windowY = root.y
            settings.windowWidth = root.width
            settings.windowHeight = root.height
            settings.windowMaximized = root.visibility === Window.Maximized
        }
    }

    PdfDocument {
        id: pdfDocument
        objectName: "pdfDocument"
        source: controller.documentUrl
        password: controller.password
    }

    function applyInitialView() {
        viewer.pageRotation = settings.rotation
        if (settings.zoomMode === 1)
            viewer.fitWidth()
        else if (settings.zoomMode === 2)
            viewer.fitPage()
        else
            viewer.setZoomPercent(settings.customZoom)
    }

    Connections {
        target: pdfDocument
        function onStatusChanged() {
            if (pdfDocument.status === PdfDocument.Ready)
                Qt.callLater(applyInitialView)
        }
    }

    function navigatePage(delta) {
        if (pdfDocument.pageCount <= 0)
            return
        viewer.goToPage(Math.max(0, Math.min(pdfDocument.pageCount - 1,
                                             viewer.currentPage + delta)))
    }

    function showSearch() {
        root.searchVisible = true
        searchBar.focusField()
    }

    function closeSearch() {
        root.searchVisible = false
        viewer.searchString = ""
        topBar.focus = true
    }

    function toggleFullscreen() {
        if (presentationMode) {
            exitPresentation()
            return
        }
        if (root.visibility === Window.FullScreen) {
            root.showNormal()
            if (settings.windowMaximized)
                root.showMaximized()
        } else {
            root.showFullScreen()
        }
    }

    function startPresentation() {
        if (pdfDocument.pageCount === 0 || presentationMode)
            return
        presentationWasFullscreen = root.visibility === Window.FullScreen
        presentationWasMaximized = root.visibility === Window.Maximized
        presentationHadTwoPages = viewer.twoPageMode
        presentationZoomMode = settings.zoomMode
        presentationScale = viewer.renderScale
        if (searchVisible)
            closeSearch()
        viewer.annotationTool = 0
        viewer.setTwoPageMode(false)
        presentationMode = true
        root.showFullScreen()
        presentationFitTimer.restart()
    }
    function exitPresentation() {
        if (!presentationMode)
            return
        presentationFitTimer.stop()
        presentationMode = false
        if (presentationWasFullscreen)
            root.showFullScreen()
        else if (presentationWasMaximized)
            root.showMaximized()
        else
            root.showNormal()
        viewer.setTwoPageMode(presentationHadTwoPages)
        settings.setZoomMode(presentationZoomMode)
        viewer.renderScale = presentationScale
    }
    Timer {
        id: presentationFitTimer
        interval: 150
        onTriggered: if (root.presentationMode) viewer.fitPage()
    }

    TopBar {
        id: topBar
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: root.presentationMode ? 0 : 50
        visible: !root.presentationMode

        documentName: controller.documentName
        currentPage: viewer.currentPage
        pageCount: pdfDocument.pageCount
        zoomPercent: viewer.zoomPercent
        recentFiles: controller.recentFiles
        annotationTool: viewer.annotationTool
        canUndoAnnotation: annotations.canUndo
        canRedoAnnotation: annotations.canRedo
        annotationsDirty: annotations.dirty
        twoPageMode: viewer.twoPageMode

        onToggleSidebar: settings.setSidebarVisible(!settings.sidebarVisible)
        onOpenClicked: controller.openDialog()
        onPreviousPage: navigatePage(-1)
        onNextPage: navigatePage(1)
        onPageEntered: function(page) { viewer.goToPage(page) }
        onZoomIn: viewer.zoomBy(1.1)
        onZoomOut: viewer.zoomBy(1.0 / 1.1)
        onZoomPercentEntered: function(value) { viewer.setZoomPercent(value) }
        onFitWidth: viewer.fitWidth()
        onFitPage: viewer.fitPage()
        onRotate: viewer.rotateBy(90)
        onSearchClicked: showSearch()
        onPrintClicked: controller.printDocument(viewer.pageRotation)
        onSaveClicked: controller.saveCopy()
        onOpenRecentRequested: function(path) { controller.openFile(path) }
        onAboutRequested: aboutDialog.open()
        onAnnotationToolRequested: function(tool) { viewer.annotationTool = tool }
        onUndoAnnotation: annotations.undo()
        onRedoAnnotation: annotations.redo()
        onToggleTwoPageMode: viewer.setTwoPageMode(!viewer.twoPageMode)
        onPresentationRequested: startPresentation()
        onPropertiesRequested: propertiesDialog.open()
    }

    Rectangle {
        id: errorBanner
        anchors.top: topBar.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: !root.presentationMode && controller.errorMessage.length > 0 ? 40 : 0
        color: "#8E3535"
        clip: true

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 6
            Text {
                Layout.fillWidth: true
                text: controller.errorMessage
                color: "#FFFFFF"
                font.pixelSize: 12
                elide: Text.ElideRight
            }
            FlatButton {
                toolTip: "Cerrar aviso"
                icon.source: "qrc:/assets/icons/close.svg"
                onClicked: controller.clearError()
            }
        }
    }

    Sidebar {
        id: sidebar
        anchors.top: errorBanner.bottom
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        width: settings.sidebarVisible && !root.presentationMode ? 250 : 0
        visible: settings.sidebarVisible && !root.presentationMode

        document: pdfDocument
        currentPage: viewer.currentPage

        Behavior on width {
            enabled: settings.sidebarVisible || sidebar.width > 0
            NumberAnimation { duration: 120; easing.type: Easing.InOutQuad }
        }

        onPageSelected: function(page) { viewer.goToPage(page) }
        onLocationSelected: function(page, location, zoom) {
            viewer.goToLocation(page, location, zoom)
        }
    }

    Item {
        id: viewerArea
        clip: true
        anchors.top: errorBanner.bottom
        anchors.bottom: parent.bottom
        anchors.left: sidebar.right
        anchors.right: parent.right

        PdfViewer {
            id: viewer
            objectName: "pdfViewer"
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.right: drawingPanel.left
            document: pdfDocument
            onTextAnnotationRequested: function(page, x, y) {
                textAnnotationDialog.page = page
                textAnnotationDialog.pageX = x
                textAnnotationDialog.pageY = y
                textAnnotationDialog.open()
            }
            onFindTextRequested: function(text) {
                showSearch()
                searchBar.text = text
            }
        }
        DrawingPanel {
            id: drawingPanel
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: visible ? 210 : 0
            visible: viewer.annotationTool === 1
            onCloseRequested: viewer.annotationTool = 0
        }
    }

    Dialog {
        id: propertiesDialog
        objectName: "propertiesDialog"
        title: "Propiedades del documento"
        modal: true
        width: Math.min(520, root.width - 40)
        height: Math.min(440, root.height - 40)
        x: (root.width - width) / 2
        y: (root.height - height) / 2
        standardButtons: Dialog.Close
        background: Rectangle { color: "#303030"; border.color: "#555555"; radius: 6 }
        header: Label { text: propertiesDialog.title; color: "#FFFFFF"; font.bold: true; padding: 16 }
        palette.window: "#303030"
        palette.button: "#444444"
        palette.buttonText: "#FFFFFF"

        ScrollView {
            anchors.fill: parent
            contentWidth: availableWidth
            ColumnLayout {
                width: parent.width
                spacing: 12
                Repeater {
                    model: [
                        { label: "Archivo", value: controller.documentName },
                        { label: "Ubicación", value: controller.documentFilePath() },
                        { label: "Tamaño", value: controller.documentFileSize() },
                        { label: "Páginas", value: String(pdfDocument.pageCount) },
                        { label: "Tamaño de página", value: (function() {
                            if (pdfDocument.pageCount <= 0) return ""
                            const size = pdfDocument.pagePointSize(Math.max(0, Math.min(viewer.currentPage, pdfDocument.pageCount - 1)))
                            return (size.width * 25.4 / 72).toFixed(1) + " × " +
                                   (size.height * 25.4 / 72).toFixed(1) + " mm"
                        })() },
                        { label: "Título", value: pdfDocument.title },
                        { label: "Autor", value: pdfDocument.author },
                        { label: "Asunto", value: pdfDocument.subject },
                        { label: "Palabras clave", value: pdfDocument.keywords },
                        { label: "Creador", value: pdfDocument.creator },
                        { label: "Productor", value: pdfDocument.producer },
                        { label: "Creación", value: Qt.formatDateTime(pdfDocument.creationDate, "dd/MM/yyyy HH:mm") },
                        { label: "Modificación", value: Qt.formatDateTime(pdfDocument.modificationDate, "dd/MM/yyyy HH:mm") }
                    ]
                    delegate: RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        Label {
                            Layout.preferredWidth: 130
                            text: modelData.label + ":"
                            color: "#AAAAAA"
                            font.pixelSize: 12
                            Layout.alignment: Qt.AlignTop
                        }
                        TextEdit {
                            Layout.fillWidth: true
                            text: modelData.value || "—"
                            color: "#FFFFFF"
                            font.pixelSize: 12
                            readOnly: true
                            selectByMouse: true
                            wrapMode: TextEdit.WrapAnywhere
                        }
                    }
                }
            }
        }
    }

    Dialog {
        id: textAnnotationDialog
        property int page: 0
        property real pageX: 0
        property real pageY: 0
        title: "Añadir texto"
        modal: true
        width: 380
        x: (root.width - width) / 2
        y: (root.height - height) / 2
        standardButtons: Dialog.Ok | Dialog.Cancel
        background: Rectangle { color: "#303030"; border.color: "#555555"; radius: 6 }
        header: Label { text: textAnnotationDialog.title; color: "#FFFFFF"; font.bold: true; padding: 16 }
        palette.window: "#303030"
        palette.button: "#444444"
        palette.buttonText: "#FFFFFF"
        onOpened: { annotationText.text = ""; annotationText.forceActiveFocus() }
        onAccepted: annotations.addText(page, pageX, pageY, annotationText.text)
        TextField {
            id: annotationText
            placeholderText: "Escriba una anotación"
            color: "#FFFFFF"
            placeholderTextColor: "#AAAAAA"
            selectByMouse: true
            background: Rectangle {
                color: "#252525"
                border.color: annotationText.activeFocus ? "#79A9FF" : "#666666"
                radius: 4
            }
            onAccepted: textAnnotationDialog.accept()
        }
    }

    SearchBar {
        id: searchBar
        objectName: "searchBar"
        z: 20
        visible: root.searchVisible
        anchors.top: parent.top
        anchors.topMargin: 6
        anchors.right: parent.right
        anchors.rightMargin: 6
        width: Math.min(430, root.width - 40)
        height: 38

        matchCount: viewer.searchModel ? viewer.searchModel.count : 0
        currentMatch: viewer.searchModel ? viewer.searchModel.currentResult : -1

        onTextChanged: viewer.searchString = text
        onNext: viewer.searchForward()
        onPrevious: viewer.searchBack()
        onClosed: closeSearch()
    }

    Binding {
        target: searchBar
        property: "text"
        value: viewer.searchString
        when: !searchBar.fieldActive
    }

    DropArea {
        id: dropArea
        anchors.fill: parent
        z: 30

        onDropped: function(drop) {
            if (drop.hasUrls && drop.urls.length > 0) {
                controller.openUrl(drop.urls[0])
                drop.acceptProposedAction()
            } else if (drop.hasText && drop.text.length > 0) {
                controller.openFile(drop.text)
                drop.acceptProposedAction()
            }
        }
    }

    Dialog {
        id: passwordDialog
        title: "PDF protegido con contraseña"
        modal: true
        width: 360
        standardButtons: Dialog.Ok | Dialog.Cancel
        x: (root.width - width) / 2
        y: (root.height - height) / 2
        background: Rectangle {
            color: "#303030"
            border.color: "#555555"
            radius: 6
        }
        header: Label {
            text: passwordDialog.title
            color: "#FFFFFF"
            font.bold: true
            padding: 16
        }
        palette.window: "#303030"
        palette.button: "#444444"
        palette.buttonText: "#FFFFFF"
        palette.text: "#FFFFFF"

        onOpened: {
            passwordField.text = ""
            passwordField.forceActiveFocus()
        }
        onAccepted: controller.setPassword(passwordField.text)
        onRejected: controller.closeDocument()

        ColumnLayout {
            anchors.fill: parent
            spacing: 10
            Text {
                Layout.fillWidth: true
                text: "Este documento requiere contraseña para abrirse."
                color: "#E8EAED"
                wrapMode: Text.WordWrap
            }
            TextField {
                id: passwordField
                Layout.fillWidth: true
                placeholderText: "Contraseña"
                echoMode: TextInput.Password
                color: "#FFFFFF"
                placeholderTextColor: "#AAAAAA"
                background: Rectangle {
                    color: "#252525"
                    border.color: passwordField.activeFocus ? "#79A9FF" : "#666666"
                    radius: 4
                }
                onAccepted: passwordDialog.accept()
            }
        }
    }

    Connections {
        target: controller
        function onPasswordRequested() { passwordDialog.open() }
    }

    Dialog {
        id: aboutDialog
        title: "Acerca de Stellar PDF"
        modal: true
        width: 340
        standardButtons: Dialog.Close
        x: (root.width - width) / 2
        y: (root.height - height) / 2
        background: Rectangle {
            color: "#303030"
            border.color: "#555555"
            radius: 6
        }
        header: Label {
            text: aboutDialog.title
            color: "#FFFFFF"
            font.bold: true
            padding: 16
        }
        palette.window: "#303030"
        palette.button: "#444444"
        palette.buttonText: "#FFFFFF"
        palette.text: "#FFFFFF"

        ColumnLayout {
            anchors.fill: parent
            spacing: 8
            Text {
                Layout.fillWidth: true
                text: "Stellar PDF " + appVersion
                color: "#FFFFFF"
                font.bold: true
                font.pixelSize: 15
            }
            Text {
                Layout.fillWidth: true
                text: "Desarrollador: GBonachea\n\nVisor de PDF nativo desarrollado con C++17 y Qt 6/QML.\nRenderizado basado en Qt PDF (PDFium)."
                color: "#D0D0D0"
                wrapMode: Text.WordWrap
                font.pixelSize: 12
            }
        }
    }

    // ---------------------------------------------------------------------
    // Atajos de teclado
    // ---------------------------------------------------------------------
    Shortcut {
        sequence: "Ctrl+O"
        onActivated: controller.openDialog()
    }
    Shortcut {
        sequence: "Ctrl+Z"
        enabled: annotations.canUndo && !textAnnotationDialog.visible && !searchBar.fieldActive
        onActivated: annotations.undo()
    }
    Shortcut {
        sequences: ["Ctrl+Shift+Z", "Ctrl+Y"]
        enabled: annotations.canRedo && !textAnnotationDialog.visible && !searchBar.fieldActive
        onActivated: annotations.redo()
    }
    Shortcut {
        sequence: "Ctrl+S"
        onActivated: controller.saveCopy()
    }
    Shortcut {
        sequence: "Ctrl+P"
        onActivated: controller.printDocument(viewer.pageRotation)
    }
    Shortcut {
        sequence: "Ctrl+F"
        onActivated: showSearch()
    }
    Shortcut {
        sequence: "Ctrl+C"
        enabled: !root.textInputFocused && !passwordDialog.visible && !aboutDialog.visible &&
                 !textAnnotationDialog.visible && !propertiesDialog.visible
        onActivated: viewer.copySelection()
    }
    Shortcut {
        sequence: "Ctrl+A"
        enabled: !root.textInputFocused && !passwordDialog.visible && !aboutDialog.visible &&
                 !textAnnotationDialog.visible && !propertiesDialog.visible
        onActivated: viewer.selectAll()
    }
    Shortcut {
        sequence: "Ctrl+0"
        onActivated: viewer.setZoomPercent(100)
    }
    Shortcut {
        sequence: "Ctrl+="
        onActivated: viewer.zoomBy(1.1)
    }
    Shortcut {
        sequence: "Ctrl+-"
        onActivated: viewer.zoomBy(1.0 / 1.1)
    }
    Shortcut {
        sequence: "F11"
        onActivated: toggleFullscreen()
    }
    Shortcut {
        sequence: "Escape"
        onActivated: {
            if (root.presentationMode)
                exitPresentation()
            else if (root.searchVisible)
                closeSearch()
            else if (root.visibility === Window.FullScreen)
                toggleFullscreen()
        }
    }
    Shortcut {
        sequence: "Right"
        enabled: root.presentationMode
        onActivated: navigatePage(1)
    }
    Shortcut {
        sequence: "Left"
        enabled: root.presentationMode
        onActivated: navigatePage(-1)
    }
    Shortcut {
        sequence: "PageDown"
        enabled: !searchBar.fieldActive
        onActivated: navigatePage(1)
    }
    Shortcut {
        sequence: "PageUp"
        enabled: !searchBar.fieldActive
        onActivated: navigatePage(-1)
    }
    Shortcut {
        sequence: "Home"
        enabled: !searchBar.fieldActive
        onActivated: { if (pdfDocument.pageCount > 0) viewer.goToPage(0) }
    }
    Shortcut {
        sequence: "End"
        enabled: !searchBar.fieldActive
        onActivated: { if (pdfDocument.pageCount > 0) viewer.goToPage(pdfDocument.pageCount - 1) }
    }
}
