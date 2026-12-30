import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl.ScreenTools
import QGroundControl.Palette

CheckBox {
    id:             control
    focusPolicy:    Qt.ClickFocus
    checked:        true
    leftPadding:    0

    property var            color:          qgcPal.globalTheme === QGCPalette.Light ? "#6b7280" : "#a0a0a0"
    property bool           showSpacer:     true
    property real           spacerFactor:   0.875
    property ButtonGroup    buttonGroup:    null

    onButtonGroupChanged: {
        if (buttonGroup) {
            buttonGroup.addButton(control)
        }
    }

    QGCPalette { id: qgcPal; colorGroupEnabled: enabled }

    // design: small muted uppercase heading with letter-spacing, no divider line
    contentItem: ColumnLayout {
        QGCLabel {
            text:               control.text.toUpperCase()
            color:              control.color
            font.bold:          true
            font.pointSize:     ScreenTools.smallFontPointSize
            font.letterSpacing: 0.8
            Layout.fillWidth:   true
            Layout.topMargin:   control.showSpacer ? Math.round(ScreenTools.defaultFontPixelHeight * control.spacerFactor) : 0
            Layout.bottomMargin: Math.round(ScreenTools.defaultFontPixelHeight * 0.15)

            QGCColoredImage {
                anchors.right:          parent.right
                anchors.verticalCenter: parent.verticalCenter
                width:                  parent.height * 0.55
                height:                 width
                source:                 "/qmlimages/arrow-down.png"
                color:                  qgcPal.text
                visible:                !control.checked
            }
        }
    }

    indicator: Item {}
}
