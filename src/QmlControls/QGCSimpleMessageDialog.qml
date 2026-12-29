/****************************************************************************
 *
 * (c) 2009-2020 QGROUNDCONTROL PROJECT <http://www.qgroundcontrol.org>
 *
 * QGroundControl is licensed according to the terms in the file
 * COPYING.md in the root of the source code directory.
 *
 ****************************************************************************/

import QtQuick
import QtQuick.Layouts

import QGroundControl.Controls
import QGroundControl.Palette
import QGroundControl.ScreenTools

QGCPopupDialog {
    property alias  text:           label.text
    property var    acceptFunction: null        // Mainly used by MainRootWindow.showMessage to specify accept function in call
    property var    closeFunction:  null

    // Always use the rounded "card + full-width buttons" design for message/confirm dialogs
    _settingsLook: true

    // Compact, professional card width (was a third of the window -> far too large)
    readonly property real _cardTextWidth: Math.min(Math.max(ScreenTools.defaultFontPixelWidth * 44, headerMinWidth),
                                                     mainWindow.width * 0.34)

    onAccepted: {
        if (acceptFunction) {
            acceptFunction()
        }
    }

    onClosed: {
        if (closeFunction) {
            closeFunction()
        }
    }

    ColumnLayout {
        QGCLabel {
            id:                     label
            Layout.preferredWidth:  _cardTextWidth
            wrapMode:               Text.WordWrap
            color:                  QGroundControl.globalPalette.globalTheme === QGCPalette.Light ? "#1F2328" : "#E6EAF0"
        }
    }
}
