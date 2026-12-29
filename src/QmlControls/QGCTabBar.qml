import QtQuick
import QtQuick.Controls

import QGroundControl
import QGroundControl.Palette
import QGroundControl.Controls
import QGroundControl.ScreenTools

TabBar {
    id:         control
    padding:    4

    QGCPalette { id: qgcPal }

    // design: soft neutral pill container behind the tabs
    background: Rectangle {
        color:  qgcPal.globalTheme === QGCPalette.Light ? "#ecedf0" : "#2a3440"
        radius: 12
    }
}
