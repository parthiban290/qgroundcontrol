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
import QtQuick.Layouts
import QtPositioning

import QGroundControl
import QGroundControl.ScreenTools
import QGroundControl.Controls
import QGroundControl.Palette

ColumnLayout {
    id:         root
    spacing:    0

    property var    map
    property var    fitFunctions
    property bool   showMission:          true
    property bool   showAllItems:         true

    readonly property real _scale: Math.max(0.85, Math.min(1.25, ScreenTools.defaultFontPixelHeight / 18))
    readonly property real _rowW:  Math.round(212 * _scale)
    QGCPalette { id: qgcPal }

    QGCLabel {
        text:                qsTr("CENTER MAP ON")
        color:               qgcPal.globalTheme === QGCPalette.Light ? "#6b7280" : "#a0a0a0"
        font.pointSize:      ScreenTools.smallFontPointSize
        font.bold:           true
        font.letterSpacing:  0.8
        Layout.leftMargin:   10
        Layout.topMargin:    2
        Layout.bottomMargin: 6
    }

    PanelRowButton {
        Layout.fillWidth:      true
        Layout.preferredWidth: root._rowW
        bullet:                true
        text:                  qsTr("Mission")
        visible:               showMission
        onClicked: {
            dropPanel.hide()
            fitFunctions.fitMapViewportToMissionItems()
        }
    }

    PanelRowButton {
        Layout.fillWidth:      true
        Layout.preferredWidth: root._rowW
        bullet:                true
        text:                  qsTr("All items")
        visible:               showAllItems
        onClicked: {
            dropPanel.hide()
            fitFunctions.fitMapViewportToAllItems()
        }
    }

    PanelRowButton {
        Layout.fillWidth:      true
        Layout.preferredWidth: root._rowW
        bullet:                true
        text:                  qsTr("Launch")
        onClicked: {
            dropPanel.hide()
            map.center = fitFunctions.fitHomePosition()
        }
    }

    Rectangle {
        Layout.fillWidth:       true
        Layout.preferredHeight: 1
        Layout.topMargin:       6
        Layout.bottomMargin:    6
        color:                  qgcPal.globalTheme === QGCPalette.Light ? "#e3e4e8" : "#404040"
    }

    PanelRowButton {
        Layout.fillWidth:      true
        Layout.preferredWidth: root._rowW
        bullet:                true
        text:                  qsTr("Vehicle")
        enabled:               globals.activeVehicle && globals.activeVehicle.coordinate.isValid
        onClicked: {
            dropPanel.hide()
            map.center = globals.activeVehicle.coordinate
        }
    }

    PanelRowButton {
        Layout.fillWidth:      true
        Layout.preferredWidth: root._rowW
        bullet:                true
        text:                  qsTr("Current Location")
        enabled:               map.gcsPosition.isValid
        onClicked: {
            dropPanel.hide()
            map.center = map.gcsPosition
        }
    }

    Rectangle {
        Layout.fillWidth:       true
        Layout.preferredHeight: 1
        Layout.topMargin:       6
        Layout.bottomMargin:    6
        color:                  qgcPal.globalTheme === QGCPalette.Light ? "#e3e4e8" : "#404040"
    }

    PanelRowButton {
        Layout.fillWidth:      true
        Layout.preferredWidth: root._rowW
        bullet:                true
        text:                  qsTr("Specified Location")
        onClicked: {
            dropPanel.hide()
            map.centerToSpecifiedLocation()
        }
    }
} // Column
