import QtQuick
import QtQuick.Controls

import QGroundControl.ScreenTools
import QGroundControl.Palette

/// Settings-style action row used by the Plan view drop panels (File panel / Center flyout).
/// 36px high, rounded 8, transparent at rest, soft grey hover, muted when disabled.
Rectangle {
    id:             control

    property string text:               ""
    property string iconSource:         ""
    property bool   bullet:             false   ///< show a small dot before the label instead of an icon
    property bool   destructive:        false   ///< red label (e.g. Clear)

    signal clicked()

    readonly property bool  _light:         qgcPal.globalTheme === QGCPalette.Light
    readonly property real  _scale:         Math.max(1.0, Math.min(1.25, ScreenTools.defaultFontPixelHeight / 18))
    readonly property color _enabledColor:  _light ? "#4a5058" : "#C9CED6"
    readonly property color _hoverColor:    _light ? "#1f2328" : "#E6EAF0"
    readonly property color _disabledColor: _light ? "#9aa0a8" : "#6c727a"
    readonly property color _dangerColor:   enabled ? (_light ? "#d0342c" : "#E1544C") : (_light ? "#e2b3ae" : "#8a5551")
    readonly property color _bulletColor:   destructive ? _dangerColor : (enabled ? _enabledColor : _disabledColor)

    QGCPalette { id: qgcPal; colorGroupEnabled: enabled }

    implicitWidth:  220
    implicitHeight: Math.round(36 * _scale)
    radius:         8
    color:          (enabled && (rowMouse.containsMouse || rowMouse.pressed))
                        ? (_light ? "#ecedf0" : "#2E3B4B")
                        : "transparent"

    Row {
        id:                     row
        anchors.verticalCenter: parent.verticalCenter
        anchors.left:           parent.left
        anchors.leftMargin:     Math.round(10 * control._scale)
        spacing:                Math.round((control.bullet ? 10 : 12) * control._scale)

        // dot bullet (Center flyout rows)
        Rectangle {
            visible:            control.bullet
            width:              Math.round(8 * control._scale)
            height:             width
            radius:             width / 2
            color:              control._bulletColor
            anchors.verticalCenter: parent.verticalCenter
        }

        QGCColoredImage {
            visible:                !control.bullet && control.iconSource !== ""
            width:                  Math.round(18 * control._scale)
            height:                 width
            source:                 control.iconSource
            color:                  control.destructive ? control._dangerColor
                                            : (control.enabled ? control._enabledColor : control._disabledColor)
            fillMode:               Image.PreserveAspectFit
            sourceSize.height:      height
            anchors.verticalCenter: parent.verticalCenter
        }

        QGCLabel {
            text:                   control.text
            font.pixelSize:         Math.round(13 * control._scale)
            color:                  control.destructive ? control._dangerColor
                                            : (control.enabled
                                                ? ((rowMouse.containsMouse || rowMouse.pressed) ? control._hoverColor : control._enabledColor)
                                                : control._disabledColor)
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        id:                 rowMouse
        anchors.fill:       parent
        hoverEnabled:       true
        enabled:            control.enabled
        cursorShape:        control.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked:          control.clicked()
    }
}
