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

import QGroundControl
import QGroundControl.ScreenTools
import QGroundControl.Palette

Item {
    id:         _root
    visible:    false

    signal          clicked()
    property real   radius:             ScreenTools.isMobile ? ScreenTools.defaultFontPixelHeight * 1.75 : ScreenTools.defaultFontPixelHeight * 1.25
    property real   viewportMargins:    0
    property var    toolStrip

    // Should be an enum but that get's into the whole problem of creating a singleton which isn't worth the effort
    readonly property int dropLeft:     1
    readonly property int dropRight:    2
    readonly property int dropUp:       3
    readonly property int dropDown:     4

    readonly property real _dropMargin: ScreenTools.defaultFontPixelWidth * 1.2   // inner padding of the panel
    readonly property real _panelGap:   ScreenTools.defaultFontPixelWidth * 1.2   // gap between strip and panel

    property var    _dropEdgeTopPoint
    property alias  _dropDownComponent: panelLoader.sourceComponent
    property real   _viewportMaxTop:    0
    property real   _viewportMaxBottom: parent.parent.height - parent.y
    property real   _viewportMaxHeight: _viewportMaxBottom - _viewportMaxTop
    property var    _dropPanelCancel
    property var    _parentButton

    function show(panelEdgeTopPoint, panelComponent, parentButton) {
        _parentButton = parentButton
        _dropEdgeTopPoint = panelEdgeTopPoint
        _dropDownComponent = panelComponent
        _calcPositions()
        visible = true
        _dropPanelCancel = dropPanelCancelComponent.createObject(toolStrip.parent)
    }

    function hide() {
        if (_dropPanelCancel) {
            _dropPanelCancel.destroy()
            _parentButton.checked = false
            visible = false
            _dropDownComponent = undefined
        }
    }

    function _calcPositions() {
        var panelComponentWidth  = panelLoader.item.width
        var panelComponentHeight = panelLoader.item.height

        dropDownItem.width  = panelComponentWidth  + (_dropMargin * 2)
        dropDownItem.height = panelComponentHeight + (_dropMargin * 2)

        // standalone card to the right of the strip, top aligned with the strip
        dropDownItem.x = (toolStrip ? toolStrip.width : _dropEdgeTopPoint.x) + _panelGap
        dropDownItem.y = 0

        // keep the panel inside the viewport
        dropDownItem.y = Math.min(dropDownItem.y + dropDownItem.height, _viewportMaxBottom) - dropDownItem.height
        dropDownItem.y = Math.max(dropDownItem.y, _viewportMaxTop)
        dropDownItem.height = Math.min(dropDownItem.height, Math.max(60, _viewportMaxBottom - dropDownItem.y))
    } // function - _calcPositions

    QGCPalette { id: qgcPal }

    Component {
        // Overlay which is used to cancel the panel when the user clicks away
        id: dropPanelCancelComponent

        MouseArea {
            anchors.fill:   parent
            z:              toolStrip.z - 1
            onClicked:      dropPanel.hide()
        }
    }

    // This item is sized to hold the drop panel card
    Item {
        id: dropDownItem

        DeadMouseArea {
            anchors.fill: parent
        }

        // standalone rounded card matching the HTML design (1px border, radius 14)
        Rectangle {
            anchors.fill:   parent
            radius:         Math.round(ScreenTools.defaultFontPixelWidth * 1.4)
            color:          qgcPal.globalTheme === QGCPalette.Light ? "#ffffff" : "#202020"
            border.width:   1
            border.color:   qgcPal.globalTheme === QGCPalette.Light ? "#d6d7dc" : "#606060"
        }

        QGCFlickable {
            id:                 panelItemFlickable
            anchors.fill:       parent
            anchors.margins:    _dropMargin
            flickableDirection: Flickable.VerticalFlick
            contentWidth:       panelLoader.width
            contentHeight:      panelLoader.height

            Loader {
                id: panelLoader

                onHeightChanged:    _calcPositions()
                onWidthChanged:     _calcPositions()

                property var dropPanel: _root
            }
        }
    } // Item - dropDownItem
}
