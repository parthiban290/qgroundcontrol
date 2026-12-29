/****************************************************************************
 *
 * (c) 2009-2020 QGROUNDCONTROL PROJECT <http://www.qgroundcontrol.org>
 *
 * QGroundControl is licensed according to the terms in the file
 * COPYING.md in the root of the source code directory.
 *
 ****************************************************************************/

import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Palette
import QGroundControl.Controls
import QGroundControl.Controllers
import QGroundControl.ScreenTools

Rectangle {
    id:     _root
    color:  _cBackdrop
    z:      QGroundControl.zOrderTopMost

    signal popout()

    readonly property real  _defaultTextHeight:     ScreenTools.defaultFontPixelHeight
    readonly property real  _defaultTextWidth:      ScreenTools.defaultFontPixelWidth
    readonly property real  _horizontalMargin:      _defaultTextWidth / 2
    readonly property real  _verticalMargin:        _defaultTextHeight / 2
    readonly property real  _buttonWidth:           _defaultTextWidth * 18

    // Theme tokens (mirror AppSettings.qml / SetupView.qml)
    readonly property bool  _light:         qgcPal.globalTheme === QGCPalette.Light
    readonly property color _cContent:      _light ? "#FFFFFF" : "#202020"
    readonly property color _cBackdrop:     _light ? "#D9DADF" : "#000000"
    readonly property color _cSidebar:      _light ? "#ECEDF0" : "#404040"
    readonly property color _cLine:         _light ? "#CDCED4" : "#404040"
    readonly property color _cItemText:     _light ? "#1F2328" : "#E6EAF0"
    readonly property color _cItemHover:    _light ? "#E0E1E5" : "#222D3A"
    readonly property color _cItemSelected: _light ? "#D1D2D8" : "#2E3B4B"
    readonly property real  _frameMargin:   16
    readonly property real  _frameRadius:   18
    readonly property real  _sidebarW:      ScreenTools.defaultFontPixelWidth * 35
    readonly property real  _buttonHeight:  ScreenTools.isTinyScreen ? ScreenTools.defaultFontPixelHeight * 3 : ScreenTools.defaultFontPixelHeight * 2

    // This need to block click event leakage to underlying map.
    DeadMouseArea {
        anchors.fill: parent
    }

    QGCPalette {
        id:                 qgcPal
        colorGroupEnabled:  true
    }

    GeoTagController {
        id: geoController
    }

    // Rounded page frame
    Rectangle {
        id:                 frame
        anchors.fill:       parent
        anchors.margins:    _frameMargin
        radius:             _frameRadius
        color:              _cContent
        border.color:       _cLine
        border.width:       1
    }
    // Sidebar background: rounded on the outer corners, square on the inner edge
    Rectangle {
        id:                 sidebarBg
        anchors.left:       frame.left
        anchors.top:        frame.top
        anchors.bottom:     frame.bottom
        anchors.margins:    1
        width:              _sidebarW
        radius:             _frameRadius - 1
        color:              _cSidebar
    }
    Rectangle {
        anchors.right:      sidebarBg.right
        anchors.top:        sidebarBg.top
        anchors.bottom:     sidebarBg.bottom
        width:              _frameRadius
        color:              _cSidebar
    }
    Rectangle {
        id:                 sidebarLine
        anchors.left:       sidebarBg.right
        anchors.top:        sidebarBg.top
        anchors.bottom:     sidebarBg.bottom
        width:              1
        color:              _cLine
    }
    // Back row inside the sidebar
    Item {
        id:                 backRow
        anchors.top:        frame.top
        anchors.topMargin:  _frameMargin
        anchors.left:       frame.left
        anchors.leftMargin: 12
        width:              _sidebarW - 24
        height:             _buttonHeight
        Rectangle {
            anchors.fill:   parent
            radius:         10
            color:          backMouse.containsMouse ? _root._cItemHover : "transparent"
        }
        RowLayout {
            anchors.fill:       parent
            anchors.leftMargin: ScreenTools.defaultFontPixelWidth * 0.75
            spacing:            ScreenTools.defaultFontPixelWidth
            Item {
                Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 0.6
                Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 0.9
                Layout.alignment:       Qt.AlignVCenter
                Canvas {
                    property color arrowColor: _root._cItemText
                    onArrowColorChanged: requestPaint()
                    anchors.fill: parent
                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.reset()
                        ctx.lineWidth   = 2
                        ctx.lineCap     = "round"
                        ctx.lineJoin    = "round"
                        ctx.strokeStyle = arrowColor
                        ctx.beginPath()
                        ctx.moveTo(width - 2, 2)
                        ctx.lineTo(2, height / 2)
                        ctx.lineTo(width - 2, height - 2)
                        ctx.stroke()
                    }
                }
            }
            QGCLabel {
                Layout.fillWidth:   true
                Layout.alignment:   Qt.AlignVCenter
                verticalAlignment:  Text.AlignVCenter
                text:               qsTr("Exit Analyze Tools")
            }
        }
        MouseArea {
            id:                 backMouse
            anchors.fill:       parent
            hoverEnabled:       true
            cursorShape:        Qt.PointingHandCursor
            onClicked: {
                if (mainWindow.allowViewSwitch()) {
                    mainWindow.exitTool()
                }
            }
        }
    }

    QGCFlickable {
        id:                 buttonScroll
        width:              _sidebarW - 24
        anchors.topMargin:  _verticalMargin
        anchors.top:        backRow.bottom
        anchors.bottom:     frame.bottom
        anchors.bottomMargin: _frameMargin
        anchors.leftMargin: 12
        anchors.left:       frame.left
        contentHeight:      buttonColumn.height
        flickableDirection: Flickable.VerticalFlick
        clip:               true
        boundsBehavior:     Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {
            id:             vScrollBar
            parent:         buttonScroll.parent
            anchors.top:    buttonScroll.top
            anchors.bottom: buttonScroll.bottom
            anchors.right:  sidebarLine.left
            anchors.rightMargin: 1
            width:          4
            policy:         ScrollBar.AsNeeded
            visible:        buttonScroll.contentHeight > buttonScroll.height
            contentItem: Rectangle {
                implicitWidth:  4
                radius:         2
                color:          _root._light ? "#C0C4CC" : "#4B5563"
                opacity:        vScrollBar.active || vScrollBar.hovered ? 0.8 : 0.2
                Behavior on opacity { NumberAnimation { duration: 150 } }
            }
        }

        ColumnLayout {
            id:         buttonColumn
            width:      buttonScroll.width
            spacing:    4

            property real _maxButtonWidth: 0

            Component.onCompleted: reflowWidths()

            // I don't know why this does not work
            Connections {
                target:         QGroundControl.settingsManager.appSettings.appFontPointSize
                onValueChanged: buttonColumn.reflowWidths()
            }

            function reflowWidths() {
                buttonColumn._maxButtonWidth = 0
                for (var i = 0; i < children.length; i++) {
                    buttonColumn._maxButtonWidth = Math.max(buttonColumn._maxButtonWidth, children[i].width)
                }
                for (var j = 0; j < children.length; j++) {
                    children[j].width = buttonColumn._maxButtonWidth
                }
            }

            Repeater {
                id:     buttonRepeater
                model:  QGroundControl.corePlugin ? QGroundControl.corePlugin.analyzePages : []

                Component.onCompleted:  itemAt(0).checked = true

                ConfigButton {
                    id:                 subMenu
                    icon.source:        modelData.icon
                    autoExclusive:      true
                    text:               modelData.title

                    onClicked: {
                        panelLoader.source  = modelData.url
                        panelLoader.title   = modelData.title
                        checked             = true
                    }

                    Layout.fillWidth:   true
                    textColor:              _root._cItemText
                    padding:                ScreenTools.defaultFontPixelWidth * 0.75
                    Layout.minimumHeight:   ScreenTools.defaultFontPixelHeight * 2
                    Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 2
                    background: Rectangle {
                        radius: 10
                        color:  subMenu.checked || subMenu.pressed ? _root._cItemSelected
                                : subMenu.hovered ? _root._cItemHover
                                : "transparent"
                        Behavior on color { ColorAnimation { duration: 120 } }
                        Rectangle {
                            anchors.left:           parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            width:                  (subMenu.hovered || subMenu.checked || subMenu.pressed) ? 3 : 0
                            height:                 parent.height * 0.55
                            radius:                 2
                            color:                  subMenu.textColor
                            visible:                width > 0
                            Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                        }
                    }
                    contentItem: RowLayout {
                        spacing: ScreenTools.defaultFontPixelWidth
                        Rectangle {
                            Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 1.35
                            Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 1.35
                            Layout.alignment:       Qt.AlignVCenter
                            radius:                 7
                            color:                  "#6B7280"
                            scale:                  subMenu.hovered ? 1.1 : 1.0
                            Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                            QGCColoredImage {
                                anchors.centerIn:   parent
                                source:             subMenu.icon.source
                                color:              "#FFFFFF"
                                width:              parent.width * 0.62
                                height:             parent.height * 0.62
                                fillMode:           Image.PreserveAspectFit
                            }
                        }
                        QGCLabel {
                            Layout.fillWidth:    true
                            Layout.alignment:    Qt.AlignVCenter
                            text:                subMenu.text
                            color:               subMenu.textColor
                            font.pointSize:      ScreenTools.defaultFontPointSize * 0.95
                            horizontalAlignment: QGCLabel.AlignLeft
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        id:                     divider
        visible:                false   // visual only: sidebarLine replaces this divider
        anchors.topMargin:      _verticalMargin
        anchors.bottomMargin:   _verticalMargin
        anchors.leftMargin:     _horizontalMargin
        anchors.left:           buttonScroll.right
        anchors.top:            parent.top
        anchors.bottom:         parent.bottom
        width:                  1
        color:                  qgcPal.windowShade
    }

    Loader {
        id:                     panelLoader
        anchors.margins:        6
        anchors.left:           sidebarLine.right
        anchors.right:          frame.right
        anchors.top:            frame.top
        anchors.bottom:         frame.bottom
        source:                 "LogDownloadPage.qml"

        property string title

        Connections {
            target:     panelLoader.item
            onPopout:   mainWindow.createrWindowedAnalyzePage(panelLoader.title, panelLoader.source)
        }
    }
}
