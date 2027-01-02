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

import QGroundControl
import QGroundControl.ScreenTools
import QGroundControl.Palette

/// Drop panel that displays positioned next to the specified click position.
/// By default the panel drops to the right of the click position. If there isn't
/// enough room to the right then the panel will drop to the left.
Popup {
    id:             _root
    padding:        _innerMargin
    leftPadding:    _dropRight ? _innerMargin + _arrowPointWidth : _innerMargin
    rightPadding:   _dropRight ? _innerMargin : _innerMargin + _arrowPointWidth
    modal:          true
    focus:          true
    closePolicy:    Popup.CloseOnEscape | Popup.CloseOnPressOutside
    clip:           false
    dim:            false

    property var  sourceComponent                                               // Component to display within the popup
    property var  clickRect:        Qt.rect(0, 0, 0, 0)                         // Rectangle of clicked item - used to position drop down
    property var  dropViewPort:     Qt.rect(0, 0, parent.width, parent.height)  // Available viewport for dropdown

    property var  _qgcPal:              QGroundControl.globalPalette
    property real _innerMargin:         ScreenTools.defaultFontPixelWidth * 0.9 // Margin between content and rectanglular portion of background
    property real _arrowPointWidth:     0                                       // flat card popup (no arrow)
    property real _arrowPointPositionY: height / 2
    property bool _dropRight:           true

    onAboutToShow: _reposition()
    onWidthChanged: if (visible) _reposition()
    onHeightChanged: if (visible) _reposition()

    function _reposition() {
        // Width/height may still be 0 when AboutToShow fires (layout not resolved yet).
        // Re-run from width/height change handlers so the final layout is clamped too.
        var panelW = _root.width
        var panelH = _root.height
        if (!(panelW > 0)) panelW = _root.implicitWidth
        if (!(panelH > 0)) panelH = _root.implicitHeight

        // Viewport may be passed in as a partial rect; fall back to sensible defaults
        var vpX = (dropViewPort && !isNaN(dropViewPort.x)) ? dropViewPort.x : 0
        var vpY = (dropViewPort && !isNaN(dropViewPort.y)) ? dropViewPort.y : 0
        var vpW = (dropViewPort && !isNaN(dropViewPort.width) && dropViewPort.width > 0) ? dropViewPort.width : (parent ? parent.width : 0)
        var vpH = (dropViewPort && !isNaN(dropViewPort.height) && dropViewPort.height > 0) ? dropViewPort.height : (parent ? parent.height : 0)
        var vpLeft = vpX
        var vpRight = vpX + vpW

        // Horizontal: prefer dropping right of click, else left, always clamped into viewport
        if (panelW > 0) {
            var xPos = clickRect.x + clickRect.width
            if (xPos + panelW > vpRight) {
                _dropRight = false
                xPos = Math.min(clickRect.x - panelW, vpRight - panelW)
            } else {
                _dropRight = true
            }
            xPos = Math.max(vpLeft, Math.min(xPos, vpRight - panelW))
            if (!isNaN(xPos)) _root.x = xPos
        }

        // Vertical: centered on click, clamped into viewport
        if (panelH > 0) {
            let originalYPos = clickRect.y + (clickRect.height / 2) - panelH / 2
            var yPos = Math.max(originalYPos, vpY)
            yPos = Math.min(yPos, vpY + vpH - panelH)
            if (!isNaN(yPos)) {
                _root.y = yPos
                _arrowPointPositionY += originalYPos - yPos
            }
        }
    }

    background: Item {
        implicitWidth:  contentItem.implicitWidth + _innerMargin * 2 + _arrowPointWidth
        implicitHeight: contentItem.implicitHeight + _innerMargin * 2

        Rectangle {
            anchors.fill:   parent
            radius:         12
            color:          _qgcPal.window
            border.width:   1
            border.color:   _qgcPal.globalTheme === QGCPalette.Light ? "#d6d7dc" : "#606060"
        }
    }

    contentItem: SettingsGroupLayout {
        Loader {
            sourceComponent: _root.sourceComponent
        }
    }
}