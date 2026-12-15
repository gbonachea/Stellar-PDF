import QtQuick
import QtQuick.Controls
import QtQuick.Pdf

Item {
    id: root
    required property PdfDocument document
    required property real renderScale
    required property real pageRotation
    required property var searchModel
    required property int annotationTool
    property int currentPage: 0
    property var selectedPageItem: null
    readonly property string selectedText: selectedPageItem ? selectedPageItem.selectedText : ""
    property int visibleRow: -1
    readonly property url documentSource: document.source
    signal textRequested(int page, real x, real y)
    signal findTextRequested(string text)
    onDocumentSourceChanged: {
        currentPage = 0
        visibleRow = -1
        selectedPageItem = null
        pages.contentY = 0
    }

    function goToPage(page) {
        if (!document || document.pageCount === 0)
            return
        const target = Math.max(0, Math.min(document.pageCount - 1, page))
        currentPage = target
        visibleRow = Math.floor(target / 2)
        pages.positionViewAtIndex(visibleRow, ListView.Beginning)
        Qt.callLater(function() { root.currentPage = target })
    }

    function updateCurrentPage() {
        if (!visible || !pages.count)
            return
        const row = pages.indexAt(Math.min(pages.contentWidth - 1, pages.contentX + pages.width / 2),
                                  pages.contentY + Math.min(40, pages.height / 3))
        if (row >= 0 && row !== visibleRow) {
            visibleRow = row
            currentPage = Math.min(document.pageCount - 1, row * 2)
        }
    }

    function copySelection() {
        if (selectedPageItem)
            selectedPageItem.copyToClipboard()
    }
    function selectAll() {
        if (selectedPageItem)
            selectedPageItem.selectAll()
    }

    ListView {
        id: pages
        anchors.fill: parent
        clip: true
        model: root.visible && root.document && root.document.status === PdfDocument.Ready
               ? Math.ceil(root.document.pageCount / 2) : 0
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: 300
        spacing: 8
        ScrollBar.vertical: ScrollBar { }
        ScrollBar.horizontal: ScrollBar { }
        contentWidth: Math.max(width, (root.document ? (Math.abs(root.pageRotation % 180) === 90
                                   ? root.document.maxPageHeight : root.document.maxPageWidth) : 0)
                                   * root.renderScale * 2 + 32)
        onContentYChanged: root.updateCurrentPage()
        onMovementEnded: root.updateCurrentPage()

        delegate: Item {
            id: rowItem
            required property int index
            width: pages.contentWidth
            height: Math.max(leftPage.height, rightPage.height)
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8
                SpreadPage {
                    id: leftPage
                    document: root.document
                    page: rowItem.index * 2
                    renderScale: root.renderScale
                    pageRotation: root.pageRotation
                    searchModel: root.searchModel
                    annotationTool: root.annotationTool
                    onActivated: function(page) { root.currentPage = page; root.selectedPageItem = selection }
                    onLinkActivated: function(page, location, zoom) { root.goToPage(page) }
                    onTextRequested: function(page, x, y) { root.textRequested(page, x, y) }
                    onFindTextRequested: function(text) { root.findTextRequested(text) }
                    Component.onCompleted: if (root.currentPage === page) root.selectedPageItem = selection
                    Component.onDestruction: if (root.selectedPageItem === selection) root.selectedPageItem = null
                }
                SpreadPage {
                    id: rightPage
                    document: root.document
                    page: rowItem.index * 2 + 1
                    renderScale: root.renderScale
                    pageRotation: root.pageRotation
                    searchModel: root.searchModel
                    annotationTool: root.annotationTool
                    onActivated: function(page) { root.currentPage = page; root.selectedPageItem = selection }
                    onLinkActivated: function(page, location, zoom) { root.goToPage(page) }
                    onTextRequested: function(page, x, y) { root.textRequested(page, x, y) }
                    onFindTextRequested: function(text) { root.findTextRequested(text) }
                    Component.onCompleted: if (root.currentPage === page) root.selectedPageItem = selection
                    Component.onDestruction: if (root.selectedPageItem === selection) root.selectedPageItem = null
                }
            }
        }
    }
}
