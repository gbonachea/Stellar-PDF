import QtQuick
import QtQuick.Pdf

/**
 * Miniatura de una página. PdfPageImage renderiza de forma asíncrona y
 * ListView solo crea los delegates visibles, por lo que la carga es diferida.
 */
Item {
    id: root

    required property int pageIndex
    property PdfDocument document
    property bool selected: false

    signal clicked()

    property int thumbWidth: 132
    property size pageSize: {
        // Leer status/pageCount crea la dependencia necesaria para recalcular
        // el tamaño cuando el documento termina de cargarse.
        const status = root.document ? root.document.status : PdfDocument.Null
        const count = root.document ? root.document.pageCount : 0
        if (root.document && status === PdfDocument.Ready && root.pageIndex >= 0 && root.pageIndex < count)
            return root.document.pagePointSize(root.pageIndex)
        return Qt.size(1, 1)
    }
    property real pointWidth: Math.max(1, pageSize.width)
    property real pointHeight: Math.max(1, pageSize.height)
    property int thumbHeight: Math.min(186, Math.max(40, Math.round(thumbWidth * pointHeight / pointWidth)))

    height: thumbHeight + 32

    Rectangle {
        anchors.fill: parent
        anchors.margins: 3
        radius: 5
        color: root.selected ? "#3A3A3A" : "transparent"
        border.width: root.selected ? 2 : 0
        border.color: "#79A9FF"
    }

    Rectangle {
        id: paper
        width: root.thumbWidth
        height: root.thumbHeight
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 9
        color: "#FFFFFF"

        PdfPageImage {
            anchors.fill: parent
            document: root.document
            currentFrame: root.pageIndex
            asynchronous: true
            fillMode: Image.PreserveAspectFit
            sourceSize.width: 300
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: paper.bottom
        anchors.topMargin: 4
        text: String(root.pageIndex + 1)
        color: root.selected ? "#FFFFFF" : "#B8B8B8"
        font.pixelSize: 11
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.clicked()
    }
}
