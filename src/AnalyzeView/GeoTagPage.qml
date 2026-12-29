/****************************************************************************
 *
 * (c) 2009-2020 QGROUNDCONTROL PROJECT <http://www.qgroundcontrol.org>
 *
 * QGroundControl is licensed according to the terms in the file
 * COPYING.md in the root of the source code directory.
 *
 ****************************************************************************/

import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls
import QGroundControl.ScreenTools
import QGroundControl.Controllers
import QGroundControl.Palette

AnalyzePage {
    pageComponent: pageComponent
    pageDescription: qsTr("Used to tag a set of images from a survey mission with gps coordinates. You must provide the binary log from the flight as well as the directory which contains the images to tag.")

    // Card colors match the Application Settings cards and follow the Indoor/Outdoor theme
    readonly property bool  _light:     qgcPal.globalTheme === QGCPalette.Light
    readonly property color _cOuter:    _light ? "#F5F5F5" : "#404040"
    readonly property color _cInner:    _light ? "#FFFFFF" : "#202020"
    readonly property color _cLine:     _light ? "#E8E8E8" : "#606060"
    readonly property color _cEdge:     _light ? "#D6D7DC" : "#2A394A"
    readonly property color _cItemText: _light ? "#1F2328" : "#E6EAF0"

    readonly property real _m:          ScreenTools.defaultFontPixelHeight / 2
    readonly property real _rowH:       ScreenTools.defaultFontPixelHeight * 1.4
    readonly property real _margin:     ScreenTools.defaultFontPixelWidth * 2
    readonly property real _minWidth:   ScreenTools.defaultFontPixelWidth * 20
    readonly property real _maxWidth:   ScreenTools.defaultFontPixelWidth * 30

    Component {
        id: pageComponent

        QGCFlickable {
            id:                     cardRoot
            width:                  availableWidth
            height:                 availableHeight
            clip:                   true
            flickableDirection:     Flickable.AutoFlickIfNeeded
            contentWidth:           outerCard.width
            contentHeight:          outerCard.height

            readonly property real _labelWidth:  ScreenTools.defaultFontPixelWidth * 16
            readonly property real _buttonWidth: Math.max(ScreenTools.defaultFontPixelWidth * 32,
                                                          saveDirButton.implicitWidth + ScreenTools.defaultFontPixelWidth * 2)
            readonly property real _cardWidth:   Math.max(availableWidth, ScreenTools.defaultFontPixelWidth * 72)

            function _nextVisibleRow(index) {
                for (var i = index + 1; i < rows.children.length; i++) {
                    if (rows.children[i].visible)
                        return rows.children[i]
                }
                return null
            }

            Rectangle {
                id:                 outerCard
                width:              cardRoot._cardWidth
                implicitHeight:     outerLayout.implicitHeight + 12
                radius:             20
                color:              _cOuter
                border.color:       _cEdge
                border.width:       1

                ColumnLayout {
                    id:                 outerLayout
                    anchors.fill:       parent
                    anchors.margins:    6
                    spacing:            0

                    // Heading inside the gray card
                    ColumnLayout {
                        Layout.fillWidth:       true
                        Layout.leftMargin:      10
                        Layout.topMargin:       8
                        Layout.bottomMargin:    10
                        spacing:                2

                        QGCLabel {
                            text:           qsTr("GeoTag Images")
                            font.pointSize: ScreenTools.defaultFontPointSize + 3
                            font.bold:      true
                        }
                        QGCLabel {
                            Layout.fillWidth: true
                            text:             qsTr("Choose the flight log and image folder, then start tagging.")
                            wrapMode:         Text.WordWrap
                            font.pointSize:   ScreenTools.smallFontPointSize
                            opacity:          0.6
                        }
                    }

                    // White inner card holding the rows
                    Rectangle {
                        id:                 innerCard
                        Layout.fillWidth:   true
                        implicitHeight:     rows.implicitHeight + _m * 2
                        radius:             14
                        color:              _cInner
                        border.color:       _cLine
                        border.width:       _light ? 0 : 1

                        // soft shadow under the inner card
                        Rectangle {
                            z:                      -1
                            anchors.fill:           parent
                            anchors.topMargin:      2
                            anchors.bottomMargin:   -2
                            radius:                 parent.radius
                            color:                  "#000000"
                            opacity:                _light ? 0.07 : 0.25
                        }

                        // dividers between visible rows, inset like Application Settings
                        Repeater {
                            model: rows.children.length

                            Rectangle {
                                x:          _m
                                y:          rows.y + _item.y + _item.height + _m - 0.5
                                width:      innerCard.width - _m * 2
                                height:     1
                                color:      _cLine
                                visible:    _item.visible && _item.height > 0 && cardRoot._nextVisibleRow(index) !== null

                                property var _item: rows.children[index]
                            }
                        }

                        ColumnLayout {
                            id:      rows
                            x:       _m
                            y:       _m
                            width:   innerCard.width - _m * 2
                            spacing: _m * 2

                            RowLayout {
                                Layout.fillWidth:     true
                                Layout.minimumHeight: _rowH
                                spacing:              _margin

                                QGCLabel {
                                    text:                  qsTr("Log file")
                                    color:                 _cItemText
                                    Layout.preferredWidth: cardRoot._labelWidth
                                    verticalAlignment:     Text.AlignVCenter
                                    elide:                 Text.ElideRight
                                }
                                QGCButton {
                                    text:                   qsTr("Select log file")
                                    Layout.preferredWidth:  cardRoot._buttonWidth
                                    Layout.minimumWidth:     cardRoot._buttonWidth
                                    Layout.maximumWidth:     cardRoot._buttonWidth
                                    onClicked: openLogFile.openForLoad()

                                    QGCFileDialog {
                                        id:             openLogFile
                                        title:          qsTr("Select log file")
                                        nameFilters:    [qsTr("ULog file (*.ulg)"), qsTr("PX4 log file (*.px4log)"), qsTr("All Files (*)")]
                                        defaultSuffix:  "ulg"
                                        onAcceptedForLoad: (file) => {
                                            geoController.logFile = file
                                            close()
                                        }
                                    }
                                }
                                QGCLabel {
                                    text:                geoController.logFile
                                    color:               _cItemText
                                    elide:               Text.ElideLeft
                                    Layout.fillWidth:    true
                                    Layout.minimumWidth: ScreenTools.defaultFontPixelWidth * 8
                                    verticalAlignment:   Text.AlignVCenter
                                }
                            }

                            RowLayout {
                                Layout.fillWidth:     true
                                Layout.minimumHeight: _rowH
                                spacing:              _margin

                                QGCLabel {
                                    text:                  qsTr("Image folder")
                                    color:                 _cItemText
                                    Layout.preferredWidth: cardRoot._labelWidth
                                    verticalAlignment:     Text.AlignVCenter
                                    elide:                 Text.ElideRight
                                }
                                QGCButton {
                                    text:                   qsTr("Select image directory")
                                    Layout.preferredWidth:  cardRoot._buttonWidth
                                    Layout.minimumWidth:     cardRoot._buttonWidth
                                    Layout.maximumWidth:     cardRoot._buttonWidth
                                    onClicked: selectImageDir.openForLoad()

                                    QGCFileDialog {
                                        id:          selectImageDir
                                        title:       qsTr("Select image directory")
                                        selectFolder: true
                                        onAcceptedForLoad: (file) => {
                                            geoController.imageDirectory = file
                                            close()
                                        }
                                    }
                                }
                                QGCLabel {
                                    text:                geoController.imageDirectory
                                    color:               _cItemText
                                    elide:               Text.ElideLeft
                                    Layout.fillWidth:    true
                                    Layout.minimumWidth: ScreenTools.defaultFontPixelWidth * 8
                                    verticalAlignment:   Text.AlignVCenter
                                }
                            }

                            RowLayout {
                                Layout.fillWidth:     true
                                Layout.minimumHeight: _rowH
                                spacing:              _margin

                                QGCLabel {
                                    text:                  qsTr("Save folder")
                                    color:                 _cItemText
                                    Layout.preferredWidth: cardRoot._labelWidth
                                    verticalAlignment:     Text.AlignVCenter
                                    elide:                 Text.ElideRight
                                }
                                QGCButton {
                                    id:                     saveDirButton
                                    text:                   qsTr("(Optionally) Select save directory")
                                    Layout.preferredWidth:  cardRoot._buttonWidth
                                    Layout.minimumWidth:     cardRoot._buttonWidth
                                    Layout.maximumWidth:     cardRoot._buttonWidth
                                    onClicked: selectDestDir.openForLoad()

                                    QGCFileDialog {
                                        id:           selectDestDir
                                        title:        qsTr("Select save directory")
                                        selectFolder: true
                                        onAcceptedForLoad: (file) => {
                                            geoController.saveDirectory = file
                                            close()
                                        }
                                    }
                                }
                                QGCLabel {
                                    text: {
                                        if (geoController.saveDirectory) {
                                            return geoController.saveDirectory;
                                        } else if (geoController.imageDirectory) {
                                            return geoController.imageDirectory + qsTr("/TAGGED");
                                        } else {
                                            return qsTr("/TAGGED folder in your image folder");
                                        }
                                    }
                                    color:               _cItemText
                                    elide:               Text.ElideLeft
                                    Layout.fillWidth:    true
                                    Layout.minimumWidth: ScreenTools.defaultFontPixelWidth * 8
                                    verticalAlignment:   Text.AlignVCenter
                                }
                            }

                            // Progress row
                            RowLayout {
                                Layout.fillWidth:     true
                                Layout.minimumHeight: _rowH
                                spacing:              _margin

                                BusyIndicator {
                                    running:          (geoController.progress > 0) && (geoController.progress < 100) && !geoController.errorMessage
                                    width:            progressBar.height
                                    height:           progressBar.height
                                    Layout.alignment: Qt.AlignVCenter
                                }
                                QGCLabel {
                                    text:                  qsTr("Tagging progress")
                                    color:                 _cItemText
                                    Layout.preferredWidth: cardRoot._labelWidth
                                    verticalAlignment:     Text.AlignVCenter
                                    elide:                 Text.ElideRight
                                }
                                ProgressBar {
                                    id:               progressBar
                                    to:               100
                                    value:            geoController.progress
                                    opacity:          (geoController.progress > 0) ? 1 : 0.25
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                }
                            }

                            // Error message spans the full card width
                            QGCLabel {
                                text:                geoController.errorMessage
                                color:               "red"
                                font.bold:           true
                                font.pointSize:      ScreenTools.mediumFontPointSize
                                horizontalAlignment: Text.AlignHCenter
                                Layout.fillWidth:    true
                                Layout.alignment:    Qt.AlignHCenter
                                Layout.columnSpan:   2
                                visible:             geoController.errorMessage !== ""
                            }

                            // Action row
                            RowLayout {
                                Layout.fillWidth:     true
                                Layout.minimumHeight: _rowH
                                spacing:              _margin

                                Item { Layout.fillWidth: true }

                                QGCButton {
                                    text:                   geoController.inProgress ? qsTr("Cancel Tagging") : qsTr("Start Tagging")
                                    enabled:                (geoController.imageDirectory && geoController.logFile) || geoController.inProgress
                                    Layout.preferredWidth:  cardRoot._buttonWidth
                                    Layout.minimumWidth:     cardRoot._buttonWidth
                                    Layout.maximumWidth:     cardRoot._buttonWidth
                                    Layout.alignment:       Qt.AlignVCenter
                                    onClicked: {
                                        if (geoController.inProgress) {
                                            geoController.cancelTagging()
                                        } else {
                                            geoController.startTagging()
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
