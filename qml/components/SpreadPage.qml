import QtQuick
import QtQuick.Pdf
import QtQuick.Shapes

Item {
    id: root
    objectName: "spreadPage-" + page
    required property PdfDocument document
    required property int page
    required property real renderScale
    required property real pageRotation
    required property var searchModel
    required property int annotationTool
    property alias selection: selectionTools
    signal activated(int page)
    signal linkActivated(int page, point location, real zoom)
    signal textRequested(int page, real x, real y)
    signal findTextRequested(string text)

    readonly property bool validPage: document.status === PdfDocument.Ready &&
                                      page >= 0 && page < document.pageCount
    readonly property size pointSize: validPage ? document.pagePointSize(page) : Qt.size(0, 0)
    readonly property bool rotated: Math.abs(pageRotation % 180) === 90
    width: (rotated ? pointSize.height : pointSize.width) * renderScale
    height: (rotated ? pointSize.width : pointSize.height) * renderScale
    visible: validPage

    Rectangle {
        id: paper
        objectName: "pdfPagePaper-" + root.page
        anchors.centerIn: parent
        width: root.pointSize.width * root.renderScale
        height: root.pointSize.height * root.renderScale
        color: "white"
        rotation: root.pageRotation

        PdfPageImage {
            id: image
            anchors.fill: parent
            document: root.document
            currentFrame: root.page
            asynchronous: true
            sourceSize.width: Math.max(1, root.pointSize.width * root.renderScale * Screen.devicePixelRatio)
            fillMode: Image.PreserveAspectFit
        }

        Shape {
            anchors.fill: parent
            visible: image.status === Image.Ready
            ShapePath {
                strokeWidth: -1
                fillColor: "#80ffff00"
                scale: Qt.size(root.renderScale, root.renderScale)
                PathMultiline {
                    id: highlights
                    paths: root.searchModel ? root.searchModel.boundingPolygonsOnPage(root.page) : []
                    function refresh() { paths = root.searchModel.boundingPolygonsOnPage(root.page) }
                }
            }
            ShapePath {
                strokeWidth: -1
                fillColor: "#805a9cf5"
                scale: Qt.size(root.renderScale, root.renderScale)
                PathMultiline { paths: selection.geometry }
            }
        }
        Connections {
            target: root.searchModel
            function onCurrentPageBoundingPolygonsChanged() { highlights.refresh() }
        }

        DragHandler {
            id: selectionDrag
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.Stylus
            enabled: root.annotationTool === 0
            target: null
            onActiveChanged: if (active) {
                selectionTools.clearWord()
                root.activated(root.page)
            }
        }
        TapHandler {
            id: tap
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.Stylus
            enabled: root.annotationTool === 0
            onTapped: root.activated(root.page)
        }
        Repeater {
            model: PdfLinkModel {
                document: root.validPage ? root.document : null
                page: root.validPage ? root.page : 0
            }
            delegate: PdfLinkDelegate {
                x: rectangle.x * root.renderScale
                y: rectangle.y * root.renderScale
                width: rectangle.width * root.renderScale
                height: rectangle.height * root.renderScale
                visible: image.status === Image.Ready && root.annotationTool === 0
                onTapped: function(link) {
                    if (link.page >= 0)
                        root.linkActivated(link.page, link.location, link.zoom)
                    else
                        Qt.openUrlExternally(url)
                }
            }
        }
        PdfSelection {
            id: selection
            anchors.fill: parent
            document: root.document
            page: root.page
            renderScale: root.renderScale
            from: selectionDrag.centroid.pressPosition
            to: selectionDrag.centroid.position
            hold: !selectionDrag.active && !tap.pressed
        }
        AnnotationOverlay {
            anchors.fill: parent
            z: 50
            page: root.page
            tool: root.annotationTool
            pointScale: root.renderScale
            onTextRequested: function(page, x, y) { root.textRequested(page, x, y) }
        }
        TextSelectionTools {
            id: selectionTools
            anchors.fill: parent
            z: 51
            enabled: root.annotationTool === 0
            page: root.page
            renderScale: root.renderScale
            pdfSelection: selection
            onActivated: root.activated(root.page)
            onFindRequested: function(text) { root.findTextRequested(text) }
        }
    }
}
