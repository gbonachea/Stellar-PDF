import QtQuick
import QtQuick.Pdf

/**
 * Visor central. Envuelve PdfMultiPageView, que ya proporciona renderizado
 * asíncrono y bajo demanda, selección de texto, hipervínculos, búsqueda,
 * rotación y caché limitada mediante TableView.
 */
Item {
    id: root

    property alias document: pdfView.document
    readonly property int currentPage: twoPageMode ? twoView.currentPage : pdfView.currentPage
    property alias renderScale: pdfView.renderScale
    property alias pageRotation: pdfView.pageRotation
    property alias searchString: pdfView.searchString
    property alias searchModel: pdfView.searchModel
    readonly property string selectedText: twoPageMode ? twoView.selectedText : pdfView.selectedText
    property alias backEnabled: pdfView.backEnabled
    property alias forwardEnabled: pdfView.forwardEnabled
    property alias annotationTool: pdfView.annotationTool
    property bool twoPageMode: false
    signal textAnnotationRequested(int page, real x, real y)
    signal findTextRequested(string text)

    /*
     * Qt PDF expresa renderScale como píxels lógicos por punto PDF.
     * Un punto PDF mide 1/72 de pulgada y un píxel lógico Qt 1/96, de modo
     * que 100 % (96 DPI) corresponde a 96/72 = 4/3.
     */
    property real zoomPercent: pdfView.renderScale * 75.0

    signal documentRequested()

    onRenderScaleChanged: {
        if (settings.zoomMode === 0)
            settings.setCustomZoom(zoomPercent)
    }

    function documentReady() {
        return document && document.status === PdfDocument.Ready && document.pageCount > 0
    }

    function goToPage(page) {
        if (!documentReady())
            return
        const target = Math.max(0, Math.min(document.pageCount - 1, page))
        if (twoPageMode)
            twoView.goToPage(target)
        else
            pdfView.goToPage(target)
    }

    function goToLocation(page, location, zoom) {
        if (!documentReady())
            return
        if (twoPageMode) {
            if (zoom > 0)
                pdfView.renderScale = zoom
            twoView.goToPage(page)
        } else {
            pdfView.goToLocation(page, location, zoom && zoom > 0 ? zoom : 0)
        }
    }

    function setZoomPercent(percent) {
        const value = Math.max(7.5, Math.min(750, percent))
        settings.setZoomMode(0)
        pdfView.renderScale = value / 75.0
    }

    function zoomBy(factor) {
        setZoomPercent(zoomPercent * factor)
    }

    function fitWidth() {
        if (!documentReady())
            return
        settings.setZoomMode(1)
        pdfView.scaleToWidth(twoPageMode ? Math.max(1, (width - 24) / 2) : width, height)
    }

    function fitPage() {
        if (!documentReady())
            return
        settings.setZoomMode(2)
        pdfView.scaleToPage(twoPageMode ? Math.max(1, (width - 24) / 2) : width, height)
    }

    function rotateBy(delta) {
        pdfView.pageRotation = (((pdfView.pageRotation + delta) % 360) + 360) % 360
        settings.setRotation(pdfView.pageRotation)
    }

    function searchForward() { pdfView.searchForward() }
    function searchBack() { pdfView.searchBack() }
    function selectAll() { if (documentReady()) { if (twoPageMode) twoView.selectAll(); else pdfView.selectAll() } }
    function copySelection() { if (documentReady()) { if (twoPageMode) twoView.copySelection(); else pdfView.copySelectionToClipboard() } }
    function back() { pdfView.back() }
    function forward() { pdfView.forward() }

    StellarMultiPageView {
        id: pdfView
        anchors.fill: parent
        visible: !root.twoPageMode
        onTextAnnotationRequested: function(page, x, y) {
            root.textAnnotationRequested(page, x, y)
        }
        onFindTextRequested: function(text) { root.findTextRequested(text) }
    }
    TwoPageView {
        id: twoView
        objectName: "twoPageView"
        anchors.fill: parent
        visible: root.twoPageMode
        document: root.document
        renderScale: pdfView.renderScale
        pageRotation: pdfView.pageRotation
        searchModel: pdfView.searchModel
        annotationTool: pdfView.annotationTool
        onTextRequested: function(page, x, y) { root.textAnnotationRequested(page, x, y) }
        onFindTextRequested: function(text) { root.findTextRequested(text) }
    }
    Connections {
        target: pdfView.searchModel
        function onCurrentResultChanged() {
            if (root.twoPageMode && pdfView.searchModel.currentResultLink.valid)
                twoView.goToPage(pdfView.searchModel.currentResultLink.page)
        }
    }
    function setTwoPageMode(enabled) {
        if (enabled === twoPageMode)
            return
        const page = Math.max(0, currentPage)
        twoPageMode = enabled
        if (enabled)
            twoView.goToPage(page)
        else
            pdfView.goToPage(page)
        if (settings.zoomMode === 1)
            fitWidth()
        else if (settings.zoomMode === 2)
            fitPage()
    }

    // La mayor parte del trabajo de estabilidad del zoom lo realiza
    // PdfMultiPageView a través de QPdfPageNavigator.
    WheelHandler {
        id: zoomWheel
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        enabled: true

        onWheel: function(event) {
            if (event.modifiers & Qt.ControlModifier) {
                root.zoomBy(event.angleDelta.y > 0 ? 1.1 : 1.0 / 1.1)
                event.accepted = true
            } else {
                event.accepted = false
            }
        }
    }
}
