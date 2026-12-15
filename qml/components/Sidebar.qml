import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Pdf

/**
 * Panel lateral con pestañas de miniaturas y marcadores.
 */
Rectangle {
    id: root

    property PdfDocument document
    property int currentPage: 0

    signal pageSelected(int page)
    signal locationSelected(int page, point location, real zoom)

    color: "#252525"
    clip: true

    onCurrentPageChanged: {
        if (stack.currentIndex === 0 && currentPage >= 0 && currentPage < thumbnails.count)
            thumbnails.positionViewAtIndex(currentPage, ListView.Contain)
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 38
            color: "#202020"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 6
                anchors.rightMargin: 6
                spacing: 2

                ButtonGroup { id: tabGroup }

                Button {
                    id: thumbTab
                    Layout.preferredWidth: 112
                    Layout.fillHeight: true
                    checkable: true
                    checked: true
                    flat: true
                    text: "Miniaturas"
                    icon.source: "qrc:/assets/icons/thumbnails.svg"
                    icon.width: 16
                    icon.height: 16
                    icon.color: checked ? "#79A9FF" : "#A0A0A0"
                    ButtonGroup.group: tabGroup
                    palette.buttonText: checked ? "#FFFFFF" : "#A0A0A0"
                    contentItem: Item {
                        Row {
                            anchors.centerIn: parent
                            spacing: 5
                            Image {
                                width: 16
                                height: 16
                                anchors.verticalCenter: parent.verticalCenter
                                source: "qrc:/assets/icons/thumbnails.svg"
                                opacity: thumbTab.checked ? 1 : 0.65
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: thumbTab.text
                                color: thumbTab.checked ? "#FFFFFF" : "#A0A0A0"
                                font.pixelSize: 11
                            }
                        }
                    }
                    background: Rectangle {
                        color: thumbTab.checked ? "#333333" : "transparent"
                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 2
                            color: thumbTab.checked ? "#79A9FF" : "transparent"
                        }
                    }
                    onClicked: {
                        checked = true
                        stack.currentIndex = 0
                    }
                }

                Button {
                    id: bookmarkTab
                    objectName: "bookmarkTab"
                    Layout.preferredWidth: 112
                    Layout.fillHeight: true
                    checkable: true
                    flat: true
                    text: "Marcadores"
                    icon.source: "qrc:/assets/icons/bookmarks.svg"
                    icon.width: 16
                    icon.height: 16
                    icon.color: checked ? "#79A9FF" : "#A0A0A0"
                    ButtonGroup.group: tabGroup
                    palette.buttonText: checked ? "#FFFFFF" : "#A0A0A0"
                    contentItem: Item {
                        Row {
                            anchors.centerIn: parent
                            spacing: 5
                            Image {
                                width: 16
                                height: 16
                                anchors.verticalCenter: parent.verticalCenter
                                source: "qrc:/assets/icons/bookmarks.svg"
                                opacity: bookmarkTab.checked ? 1 : 0.65
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: bookmarkTab.text
                                color: bookmarkTab.checked ? "#FFFFFF" : "#A0A0A0"
                                font.pixelSize: 11
                            }
                        }
                    }
                    background: Rectangle {
                        color: bookmarkTab.checked ? "#333333" : "transparent"
                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 2
                            color: bookmarkTab.checked ? "#79A9FF" : "transparent"
                        }
                    }
                    onClicked: {
                        checked = true
                        stack.currentIndex = 1
                    }
                }
            }
        }

        StackLayout {
            id: stack
            Layout.fillWidth: true
            Layout.fillHeight: true

            ListView {
                id: thumbnails
                clip: true
                cacheBuffer: 260
                model: root.document ? root.document.pageCount : 0
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                    contentItem: Rectangle {
                        implicitWidth: 6
                        color: "#5A5A5A"
                        radius: 3
                    }
                }
                delegate: Thumbnail {
                    required property int index
                    width: thumbnails.width - 12
                    pageIndex: index
                    document: root.document
                    selected: root.currentPage === index
                    onClicked: root.pageSelected(index)
                }
            }

            Item {
                TreeView {
                    id: bookmarkList
                    objectName: "bookmarkTree"
                    anchors.fill: parent
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: PdfBookmarkModel { document: root.document }
                    columnWidthProvider: function(column) { return bookmarkList.width }
                    onWidthChanged: forceLayout()
                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded
                        contentItem: Rectangle {
                            implicitWidth: 6
                            color: "#5A5A5A"
                            radius: 3
                        }
                    }
                    delegate: Item {
                        id: bookmarkRow
                        required property int row
                        required property int depth
                        required property bool hasChildren
                        required property bool expanded
                        required property string title
                        required property int page
                        required property point location
                        required property real zoom
                        implicitWidth: bookmarkList.width
                        implicitHeight: 34

                        Rectangle {
                            anchors.fill: parent
                            color: area.containsMouse ? "#333333" : "transparent"
                        }

                        Text {
                            id: disclosure
                            x: 8 + bookmarkRow.depth * 14
                            width: 18
                            anchors.verticalCenter: parent.verticalCenter
                            text: bookmarkRow.hasChildren ? (bookmarkRow.expanded ? "▾" : "▸") : ""
                            color: "#BDBDBD"
                            horizontalAlignment: Text.AlignHCenter
                            font.pixelSize: 13
                        }

                        Text {
                            id: titleText
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: disclosure.right
                            anchors.right: pageNumber.left
                            anchors.rightMargin: 4
                            text: bookmarkRow.title
                            color: "#E8EAED"
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }

                        Text {
                            id: pageNumber
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            text: bookmarkRow.page >= 0 ? String(bookmarkRow.page + 1) : ""
                            color: "#8A8A8A"
                            font.pixelSize: 11
                        }

                        MouseArea {
                            id: area
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: function(mouse) {
                                if (bookmarkRow.hasChildren && mouse.x < disclosure.x + disclosure.width)
                                    bookmarkList.toggleExpanded(bookmarkRow.row)
                                else if (bookmarkRow.page >= 0)
                                    root.locationSelected(bookmarkRow.page, bookmarkRow.location, bookmarkRow.zoom)
                                else if (bookmarkRow.hasChildren)
                                    bookmarkList.toggleExpanded(bookmarkRow.row)
                            }
                        }
                    }
                }

                Text {
                    visible: bookmarkList.rows === 0
                    anchors.centerIn: parent
                    width: parent.width - 24
                    text: root.document && root.document.pageCount > 0
                          ? "Este documento no tiene marcadores"
                          : "Abra un PDF para ver sus marcadores"
                    color: "#8A8A8A"
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }
    }
}
