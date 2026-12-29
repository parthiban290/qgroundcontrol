import QtQuick
import QtQuick.Controls

import QGroundControl
import QGroundControl.ScreenTools
import QGroundControl.Controls
import QGroundControl.Palette

QGCFlickable {
    height:         outerEditorRect.height
    contentHeight:  outerEditorRect.height
    clip:           true

    property var controller ///< RallyPointController

    readonly property real  _margin: ScreenTools.defaultFontPixelWidth / 2
    readonly property real  _radius: ScreenTools.defaultFontPixelWidth / 2
    readonly property bool  _light:  qgcPal.globalTheme === QGCPalette.Light

    QGCPalette { id: qgcPal }

    Rectangle {
        id:     outerEditorRect
        width:  parent.width
        height: innerEditorRect.y + innerEditorRect.height + (_margin * 2)
        radius: 0
        color:  "transparent"

        QGCLabel {
            id:                 editorLabel
            height:             0
            visible:            false
            anchors.margins:    _margin
            anchors.left:       parent.left
            anchors.top:        parent.top
            text:               qsTr("Rally Points")
        }

        Rectangle {
            id:                 innerEditorRect
            anchors.margins:    _margin
            anchors.left:       parent.left
            anchors.right:      parent.right
            anchors.top:        editorLabel.bottom
            height:             infoLabel.height
                                + (emptyState.visible ? Math.round(ScreenTools.defaultFontPixelHeight * 0.5) + emptyState.height : 0)
                                + (_margin * 2)
            color:              "transparent"
            radius:             0

            QGCLabel {
                id:                 infoLabel
                anchors.margins:    _margin
                anchors.top:        parent.top
                anchors.left:       parent.left
                anchors.right:      parent.right
                wrapMode:           Text.WordWrap
                color:              _light ? "#4a5058" : "#C9CED6"
                font.pixelSize:     Math.round(ScreenTools.defaultFontPixelHeight * 0.72)
                text:               qsTr("Alternate landing points used when returning to launch.")
            }

            // design: dashed empty-state card when no rally points exist yet
            Rectangle {
                id:                 emptyState
                anchors.top:        infoLabel.bottom
                anchors.left:       parent.left
                anchors.right:      parent.right
                anchors.topMargin:  Math.round(ScreenTools.defaultFontPixelHeight * 0.5)
                height:             emptyCol.implicitHeight + Math.round(ScreenTools.defaultFontPixelHeight * 1.8)
                radius:             10
                color:              _light ? "#ffffff" : "#202020"
                border.width:       1
                border.color:       _light ? "#cdced4" : "#606060"
                visible:            controller ? controller.points.count === 0 : false

                Column {
                    id:                     emptyCol
                    anchors.centerIn:       parent
                    spacing:                Math.round(ScreenTools.defaultFontPixelHeight * 0.15)

                    QGCLabel {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text:               qsTr("No rally points")
                        color:              _light ? "#1f2328" : "#E6EAF0"
                        font.pixelSize:     Math.round(ScreenTools.defaultFontPixelHeight * 0.72)
                        font.weight:        Font.DemiBold
                    }

                    QGCLabel {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width:              Math.min(implicitWidth, emptyState.width - 16)
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode:           Text.WordWrap
                        text:               qsTr("Pick the Rally Point tool, then tap the map")
                        color:              _light ? "#6b7280" : "#a0a0a0"
                        font.pixelSize:     Math.round(ScreenTools.defaultFontPixelHeight * 0.66)
                    }
                }
            }

            /*
            QGCLabel {
                id:                 helpLabel
                anchors.margins:    _margin
                anchors.left:       parent.left
                anchors.right:      parent.right
                anchors.top:        infoLabel.bottom
                wrapMode:           Text.WordWrap
                text:               controller.supported ?
                                        qsTr("Click in the map to add new rally points.") :
                                        qsTr("This vehicle does not support Rally Points.")
            }
            */
        }
    }
}
