/****************************************************************************
 *
 * (c) 2009-2022 QGROUNDCONTROL PROJECT <http://www.qgroundcontrol.org>
 *
 * QGroundControl is licensed according to the terms in the file
 * COPYING.md in the root of the source code directory.
 *
 ****************************************************************************/

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls
import QGroundControl.MultiVehicleManager
import QGroundControl.ScreenTools
import QGroundControl.Palette
import QGroundControl.FactSystem
import QGroundControl.FactControls

// custom: connection popover - links as rows, autoconnect as a 2-column chip grid.
ToolIndicatorPage {
    id:         control
    showExpand: true

    property var    linkConfigs:            QGroundControl.linkManager.linkConfigurations
    property bool   noLinks:                true
    property var    editingConfig:          null
    property var    autoConnectSettings:    QGroundControl.settingsManager.autoConnectSettings

    Component.onCompleted: {
        for (var i = 0; i < linkConfigs.count; i++) {
            var linkConfig = linkConfigs.get(i)
            if (!linkConfig.dynamic && !linkConfig.isAutoConnect) {
                noLinks = false
                break
            }
        }
    }

    contentComponent: Component {
        ColumnLayout {
            implicitWidth: Math.round(ScreenTools.defaultFontPixelWidth * 20)
            spacing: 4

            QGCLabel {
                text:               qsTr("LINKS")
                font.pointSize:     ScreenTools.smallFontPointSize
                font.letterSpacing: 1.2
                opacity:            0.55
                visible:            !control.noLinks
            }

            QGCLabel {
                text:       qsTr("No Links Configured")
                visible:    control.noLinks
                opacity:    0.7
            }

            Repeater {
                model: control.linkConfigs

                delegate: Rectangle {
                    id:                     linkRow
                    readonly property bool  connected: !!object.link
                    Layout.preferredWidth:  Math.round(ScreenTools.defaultFontPixelWidth * 26)
                    Layout.preferredHeight: Math.round(ScreenTools.defaultFontPixelHeight * 2)
                    visible:                !object.dynamic
                    radius:                 8
                    color:                  (rowMouse.containsMouse && !linkRow.connected)
                                                ? QGroundControl.globalPalette.buttonHighlight : "transparent"
                    border.color:           QGroundControl.globalPalette.groupBorder
                    border.width:           1

                    QGCLabel {
                        anchors.left:           parent.left
                        anchors.leftMargin:     10
                        anchors.verticalCenter: parent.verticalCenter
                        text:                   object.name
                        color:                  QGroundControl.globalPalette.text
                    }

                    // status: filled dot when connected, hollow when available
                    Rectangle {
                        anchors.right:          parent.right
                        anchors.rightMargin:    10
                        anchors.verticalCenter: parent.verticalCenter
                        width:                  8
                        height:                 8
                        radius:                 4
                        color:                  linkRow.connected ? QGroundControl.globalPalette.colorGreen : "transparent"
                        border.color:           linkRow.connected ? "transparent" : QGroundControl.globalPalette.groupBorder
                        border.width:           1
                    }

                    MouseArea {
                        id:             rowMouse
                        anchors.fill:   parent
                        hoverEnabled:   true
                        enabled:        !linkRow.connected
                        cursorShape:    Qt.PointingHandCursor
                        onClicked: {
                            QGroundControl.linkManager.createConnectedLink(object)
                            mainWindow.closeIndicatorDrawer()
                        }
                    }
                }
            }
        }
    }

    expandedComponent: Component {
        ColumnLayout {
            implicitWidth: Math.round(ScreenTools.defaultFontPixelWidth * 34)
            spacing: Math.round(ScreenTools.defaultFontPixelHeight / 2)

            QGCLabel {
                text:               qsTr("AUTOCONNECT")
                font.pointSize:     ScreenTools.smallFontPointSize
                font.letterSpacing: 1.2
                opacity:            0.55
                visible:            control.autoConnectSettings.visible
            }

            GridLayout {
                Layout.preferredWidth: Math.round(ScreenTools.defaultFontPixelWidth * 34)
                columns:            2
                columnSpacing:      6
                rowSpacing:         6
                visible:            control.autoConnectSettings.visible

                Repeater {
                    id: autoConnectRepeater

                    model: [
                        control.autoConnectSettings.autoConnectPixhawk,
                        control.autoConnectSettings.autoConnectSiKRadio,
                        control.autoConnectSettings.autoConnectLibrePilot,
                        control.autoConnectSettings.autoConnectUDP,
                        control.autoConnectSettings.autoConnectZeroConf,
                        control.autoConnectSettings.autoConnectRTKGPS,
                    ]

                    property var names: [ qsTr("Pixhawk"), qsTr("SiK Radio"), qsTr("LibrePilot"), qsTr("UDP"), qsTr("Zero-Conf"), qsTr("RTK") ]

                    delegate: Rectangle {
                        Layout.fillWidth:       true
                        Layout.preferredWidth:  Math.round(ScreenTools.defaultFontPixelWidth * 16)
                        Layout.minimumWidth:    Math.round(ScreenTools.defaultFontPixelWidth * 16)
                        Layout.preferredHeight: Math.round(ScreenTools.defaultFontPixelHeight * 2)
                        visible:                modelData.visible
                        radius:                 8
                        color:                  "transparent"
                        border.color:           QGroundControl.globalPalette.groupBorder
                        border.width:           1
                        clip:                   true

                        QGCLabel {
                            anchors.left:           parent.left
                            anchors.leftMargin:     8
                            anchors.right:          switchSlider.left
                            anchors.rightMargin:    4
                            anchors.verticalCenter: parent.verticalCenter
                            text:                   autoConnectRepeater.names[index]
                            elide:                  Text.ElideRight
                            color:                  QGroundControl.globalPalette.text
                        }

                        FactCheckBoxSlider {
                            id:                     switchSlider
                            anchors.right:          parent.right
                            anchors.rightMargin:    4
                            anchors.verticalCenter: parent.verticalCenter
                            fact:                   modelData
                        }
                    }
                }
            }

            QGCButton {
                Layout.preferredWidth: Math.round(ScreenTools.defaultFontPixelWidth * 26)
                text:                  qsTr("Configure links")
                onClicked: {
                    mainWindow.showSettingsTool(qsTr("Comm Links"))
                    mainWindow.closeIndicatorDrawer()
                }
            }
        }
    }
}
