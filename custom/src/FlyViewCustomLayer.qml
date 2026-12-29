import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts
import QGroundControl
import QGroundControl.Controls
import QGroundControl.Palette
import QGroundControl.ScreenTools
import Custom.Widgets
import QGroundControl.Toolbar
import QGroundControl.FlightMap
import QGroundControl.FactControls
import Qt.labs.folderlistmodel 2.15
import QtCore

Item {
    id: _root
    anchors.fill: parent

    property var parentToolInsets
    property var mapControl

    property var totalToolInsets: _totalToolInsets

    QGCToolInsets {
        id: _totalToolInsets
    }

    // ══════════════════════════════════════
    // RESPONSIVE SCALE (1.0 at 1920x1080)
    // ══════════════════════════════════════
    readonly property real _u: Math.max(0.7, Math.min(1.4, Math.min(width / 1920, height / 1080)))

    // Font sizes
    readonly property int _fsXS: Math.max(9,  Math.round(10 * _u))
    readonly property int _fsS:  Math.max(10, Math.round(11 * _u))
    readonly property int _fsM:  Math.max(11, Math.round(13 * _u))
    readonly property int _fsL:  Math.max(13, Math.round(15 * _u))
    readonly property int _fsXL: Math.max(15, Math.round(18 * _u))

    // Colors (follow Color Scheme: Indoor = dark, Outdoor = light; same palette as Application Settings)
    readonly property bool  _light:   qgcPal.globalTheme === QGCPalette.Light
    readonly property color _cPanel:  _light ? "#ECEDF0" : "#404040"   // outer cards (sidebar color)
    readonly property color _cCard:   _light ? "#FFFFFF" : "#202020"   // top bar, footer, tiles (content color)
    readonly property color _cBorder: _light ? "#D6D7DC" : "#606060"
    readonly property color _cHover:  _light ? "#E0E1E5" : "#222D3A"  // _cItemHover
    readonly property color _cSel:    _light ? "#D1D2D8" : "#2E3B4B"   // _cItemSelected
    readonly property color _cLine:   _light ? "#CDCED4" : "#404040"
    readonly property color _cText:   _light ? "#1F2328" : "#E6EAF0"   // _cItemText
    readonly property color _cSoft:   _light ? "#4A5058" : "#C8CCD2"
    readonly property color _cMuted:  _light ? "#6B7280" : "#A0A0A0"
    readonly property color _cAccent: _light ? "#1F7AFF" : "#4DA3FF"
    readonly property color _cGood:   _light ? "#1E9E6E" : "#27BF89"
    readonly property color _cWarn:   _light ? "#C9821A" : "#F7B24A"
    readonly property color _cBad:    _light ? "#D0342C" : "#E1544C"
    readonly property color _cPh:     _light ? "#8A8F98" : "#8A8F98"   // single placeholder colour for every "--"
    readonly property color _cShadow: _light ? "#14000000" : "#40000000"

    // Layout sizes
    readonly property real _navMargins: Math.round(10 * _u)                            // navbar floats off the screen edges
    readonly property real _sidebarW_Collapsed: Math.max(56,  Math.round(70 * _u))
    readonly property real _sidebarW_Expanded:  Math.max(180, Math.round(220 * _u))
    readonly property real _leftPanelW:  Math.max(250, Math.min(width * 0.20, 440))
    readonly property real _rightPanelW: Math.max(250, Math.min(width * 0.20, 440))
    readonly property real _footerBaseH: Math.max(150, Math.min(height * 0.22, 260))   // left footer panel height
    readonly property real _footerMaxH:  Math.max(_footerBaseH, height - 24)
    property real _footerExtra: 0                                                      // extra height added by dragging
    property bool _pageWide: false                                                     // embedded pages need the wider sheet
    readonly property real _footerH: Math.min(_footerMaxH, _footerBaseH + _footerExtra)
    property bool footerOpen: true                                                     // left footer panel open
    readonly property color _boxBorder: _cBorder

    readonly property real customLeftInset: 0
    readonly property real customRightInset: 0
    readonly property real customBottomInset: 0                                           // footer floats over the map (bottom-sheet style)
    readonly property real customTopInset: 0                                              // no top bar: the map runs to the top edge

    property var   _activeVehicle:      QGroundControl.multiVehicleManager.activeVehicle
    property bool  _communicationLost:  _activeVehicle ? _activeVehicle.vehicleLinkManager.communicationLost : false
    property color _mainStatusBGColor:  "transparent"

    property real _heading:           _activeVehicle ? _activeVehicle.heading.rawValue : 0
    property real _indicatorsHeight:  ScreenTools.defaultFontPixelHeight

    property var _battery: (_activeVehicle && _activeVehicle.batteries.count > 0) ? _activeVehicle.batteries.get(0) : null
    QGCPalette { id: qgcPal }



    function _fmt(fact, digits) {
        if (!fact) return qsTr("--")
        var v = fact.value
        if (v === undefined || isNaN(v)) return qsTr("--")
        return v.toFixed(digits) + " " + fact.units
    }

    function _findbattery() {
        if (!_activeVehicle) return null
        if (_activeVehicle.battery) return _activeVehicle.battery
        if (_activeVehicle.batteries && _activeVehicle.batteries.count > 0) return _activeVehicle.batteries.get(0)
        return null
    }

    function _statusValue(key) {
        if (!_activeVehicle) {
            if (key === "lat" || key === "lon") return qsTr("--")
            return key === "connection" ? qsTr("Disconnected") : qsTr("No status")
        }
        var b = _findbattery()
        switch (key) {
        case "connection": return _communicationLost ? qsTr("Comms Lost") : qsTr("Connected")
        case "type":
            if (_activeVehicle.vtol)       return qsTr("VTOL")
            if (_activeVehicle.fixedWing)  return qsTr("Fixed Wing")
            if (_activeVehicle.multiRotor) return qsTr("Multirotor")
            if (_activeVehicle.rover)      return qsTr("Rover")
            if (_activeVehicle.sub)        return qsTr("Submarine")
            return qsTr("--")
        case "mode":       return _activeVehicle.flightMode
        case "armed":      return _activeVehicle.armed ? qsTr("Yes") : qsTr("No")
        case "battery":    return b ? _fmt(b.percentRemaining, 0) : qsTr("--")
        case "gps":        return qsTr("HDOP ") + _activeVehicle.gps.hdop.rawValue.toFixed(1)
        case "sats":       return _activeVehicle.gps.count.rawValue
        case "alt":        return _fmt(_activeVehicle.altitudeRelative, 1)
        case "speed":      return _fmt(_activeVehicle.groundSpeed, 1)
        case "heading":    return _activeVehicle.heading.rawValue.toFixed(0) + "°"
        case "lat": return _activeVehicle.coordinate.isValid ? _activeVehicle.coordinate.latitude.toFixed(6)  : qsTr("--")
        case "lon": return _activeVehicle.coordinate.isValid ? _activeVehicle.coordinate.longitude.toFixed(6) : qsTr("--")
        }
        return qsTr("--")
    }

    // Visual only: color of each status value
    function _statusColor(key) {
        if (!_activeVehicle) return key === "connection" ? _cWarn : _cMuted
        switch (key) {
        case "connection": return _communicationLost ? _cBad : _cGood
        case "armed":      return _activeVehicle.armed ? _cWarn : _cText
        case "mode":       return _cAccent
        }
        return _cText
    }

    // ---- Mission summary (footer right) ----
    property var  _missionCtrl: (parent && parent.planController) ? parent.planController.missionController : null
    property real _mbPerPhoto:  14.4    // average size of one photo in MB, change to match your camera

    function _surveyItem() {
        if (!_missionCtrl || !_missionCtrl.visualItems) return null
        var items = _missionCtrl.visualItems
        for (var i = 0; i < items.count; i++) {
            var it = items.get(i)
            if (it && it.cameraShots !== undefined) return it
        }
        return null
    }

    function _fmtDist(m) {
        if (m === undefined || isNaN(m) || m <= 0) return qsTr("--")
        return m >= 1000 ? (m / 1000).toFixed(2) + " km" : Math.round(m) + " m"
    }

    function _fmtTime(s) {
        if (s === undefined || isNaN(s) || s <= 0) return qsTr("--")
        return Math.floor(s / 60) + "m " + Math.round(s % 60) + "s"
    }

    function _summaryValue(key) {
        var mc = _missionCtrl
        var sv = _surveyItem()
        switch (key) {
        case "gsd":      return (sv && sv.cameraCalc && sv.cameraCalc.imageDensity) ? _fmt(sv.cameraCalc.imageDensity, 1) : qsTr("--")
        case "photos":   return sv ? sv.cameraShots : qsTr("--")
        case "lines":    return (sv && sv.visualTransectPoints) ? Math.round(sv.visualTransectPoints.length / 2) : qsTr("--")
        case "distance": return mc ? _fmtDist(mc.missionDistance) : qsTr("--")
        case "time":     return mc ? _fmtTime(mc.missionTime) : qsTr("--")
        case "area":     return (sv && sv.coveredArea > 0) ? Math.round(sv.coveredArea) + " m²" : qsTr("--")
        case "data":     return (sv && sv.cameraShots > 0) ? Math.round(sv.cameraShots * _mbPerPhoto) + " MB" : qsTr("--")
        }
        return qsTr("--")
    }

    function _firstMode(names) {
        if (!_activeVehicle || !_activeVehicle.flightModes) return ""
        for (var i = 0; i < names.length; i++) {
            if (_activeVehicle.flightModes.indexOf(names[i]) >= 0) return names[i]
        }
        return ""
    }
    function _pauseModeName()   { return _firstMode(["Hold", "Brake", "Loiter", "Pause"]) }
    function _missionModeName() { return _firstMode(["Mission", "Auto"]) }
    function _isPaused()        { return !!_activeVehicle && _pauseModeName()   !== "" && _activeVehicle.flightMode === _pauseModeName() }
    function _isMissionMode()   { return !!_activeVehicle && _missionModeName() !== "" && _activeVehicle.flightMode === _missionModeName() }


    // ---- Footer: telemetry page + drone control helpers ----
    readonly property bool _canMove: !!_activeVehicle && _activeVehicle.armed && _activeVehicle.flying

    function _telUnit(key) {
        return (key === "vs" || key === "gs") ? "m/s" : (key === "time" ? "" : "m")
    }

    function _tel(key) {
        if (key === "time")
            return { v: _activeVehicle ? _activeVehicle.flightTime.valueString : "--", u: "" }
        var f = null
        if (_activeVehicle) {
            switch (key) {
            case "alt":  f = _activeVehicle.altitudeRelative; break
            case "vs":   f = _activeVehicle.climbRate;        break
            case "msl":  f = _activeVehicle.altitudeAMSL;     break
            case "gs":   f = _activeVehicle.groundSpeed;      break
            case "home": f = _activeVehicle.distanceToHome;   break
            }
        }
        if (!f || f.value === undefined || isNaN(f.value))
            return { v: "--", u: _telUnit(key) }
        var n = Math.abs(f.value) < 0.05 ? 0 : f.value
        return { v: n.toFixed(1), u: f.units }
    }

    // bearingOffset: 0 = forward, 90 = right, -90 = left, 180 = back (relative to vehicle heading)
    function _moveVehicle(bearingOffset, meters) {
        if (!_canMove || !_activeVehicle.coordinate.isValid) return
        var az = (_heading + bearingOffset + 360) % 360
        _activeVehicle.guidedModeGotoLocation(_activeVehicle.coordinate.atDistanceAndAzimuth(meters, az))
    }

    function _changeAlt(delta) {
        if (!_canMove) return
        _activeVehicle.guidedModeChangeAltitude(delta, false)
    }

    function _openStatusTab() {
        for (var i = 0; i < missionCard._tabs.length; i++) {
            if (missionCard._tabs[i].key === "status") { missionCard._tab = i; break }
        }
        // OPTIONAL, only if you added the drag-resize footer: open it to a
        // compact, professional height (about 40% of the window, capped).
        var target = Math.max(_footerBaseH, Math.min(_footerMaxH, Math.min(height * 0.38, 430)))
        _footerExtra = Math.max(_footerExtra, target - _footerBaseH)
    }

    // ══════════════════════════════════════
    // 0. TOP NAVBAR
    // ══════════════════════════════════════
    // (the old full-width navbar block was deleted: the map now runs to the top edge
    //  and the burger + status live in the floating map chips in section 0b)

    // 0b. FLOATING MAP CHIPS + LINKS CARDS
    //     (no top bar: the map runs edge to edge)
    // ══════════════════════════════════════
    readonly property real   _chipH: Math.max(36, Math.round(40 * _u))
    readonly property real   _chipX: Math.round(10 * _u)                    // aligned with the floating tool strip below
    readonly property real   _chipY: Math.round(10 * _u)
    // the floating tool strip is 8 * defaultFontPixelWidth wide and hugs the left
    // edge, so cards and the menu start to its right - never on top of Takeoff
    readonly property real   _stripRight: Math.round(ScreenTools.defaultFontPixelWidth * 9) + Math.round(8 * _u)
    property bool linksOpen: mainWindow._customLinksOpen
    property bool _linksExpanded: false
    property var _linkList: []
    onLinksOpenChanged: {
        if (!linksOpen) {
            _linksExpanded = false
        } else {
            _refreshLinks()
        }
    }

    // snapshot the link model on open: binding a Repeater straight to
    // linkManager.linkConfigurations crashes during startup config load
    function _refreshLinks() {
        var out = []
        var model = QGroundControl.linkManager.linkConfigurations
        if (model) {
            for (var i = 0; i < model.count; i++) {
                var cfg = model.get(i)
                if (cfg && !cfg.dynamic) out.push(cfg)
            }
        }
        _linkList = out
    }

    readonly property var _autoConnectFacts: [
        { fact: QGroundControl.settingsManager.autoConnectSettings.autoConnectPixhawk,   name: qsTr("Pixhawk") },
        { fact: QGroundControl.settingsManager.autoConnectSettings.autoConnectSiKRadio, name: qsTr("SiK Radio") },
        { fact: QGroundControl.settingsManager.autoConnectSettings.autoConnectLibrePilot, name: qsTr("LibrePilot") },
        { fact: QGroundControl.settingsManager.autoConnectSettings.autoConnectUDP,       name: qsTr("UDP") },
        { fact: QGroundControl.settingsManager.autoConnectSettings.autoConnectZeroConf,  name: qsTr("Zero-Conf") },
        { fact: QGroundControl.settingsManager.autoConnectSettings.autoConnectRTKGPS,    name: qsTr("RTK") }
    ]

    // click-away only while a card is open (does not affect the instruments drawer)
    MouseArea {
        id: linksScrim
        anchors.fill: parent
        z: 12
        visible: _root.linksOpen
        onClicked: mainWindow._customLinksOpen = false
    }

    // hamburger - floats on the map, left of the status pill
    Rectangle {
        id: mapBurger
        x: _root._chipX
        y: _root._chipY
        width: _root._chipH
        height: _root._chipH
        radius: 10
        color: burgerMouse.containsMouse ? _cHover : _cCard
        border.color: _cBorder
        border.width: 1
        z: 13
        scale: burgerMouse.pressed ? 0.96 : (burgerMouse.containsMouse ? 1.04 : 1.0)
        Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 120 } }

        Column {
            anchors.centerIn: parent
            spacing: Math.max(3, Math.round(4 * _root._u))
            Repeater {
                model: 3
                Rectangle {
                    width: Math.round(mapBurger.width * 0.44)
                    height: Math.max(1, Math.round(2 * _root._u))
                    radius: height / 2
                    color: _root._cText
                }
            }
        }

        MouseArea {
            id: burgerMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: drawer.open()
        }
    }

    // status pill - "Disconnected" floats on the map
    Rectangle {
        id: statusChip
        anchors.left: mapBurger.right
        anchors.leftMargin: Math.round(8 * _root._u)
        anchors.verticalCenter: mapBurger.verticalCenter
        width: statusRow.width + Math.round(22 * _root._u)
        height: _root._chipH
        radius: height / 2
        color: statusMouse.containsMouse ? _cHover : _cCard
        border.color: _cBorder
        border.width: 1
        z: 13

        Row {
            id: statusRow
            width: implicitWidth
            anchors.centerIn: parent
            spacing: Math.round(8 * _root._u)

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(6, Math.round(7 * _root._u))
                height: width
                radius: width / 2
                color: _root._activeVehicle ? (mainWindow ? _root._cGood : _root._cGood) : _root._cMuted
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: _root._activeVehicle ? qsTr("Connected") : qsTr("Disconnected")
                color: _root._cText
                font.pixelSize: _root._fsM
            }

            QGCColoredImage {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(11 * _root._u)
                height: width
                source: "/res/chevron-down.svg"
                color: _root._cMuted
                fillMode: Image.PreserveAspectFit
                rotation: _root.linksOpen ? 180 : 0
                Behavior on rotation { NumberAnimation { duration: 150 } }
            }
        }

        MouseArea {
            id: statusMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: mainWindow._customLinksOpen = !mainWindow._customLinksOpen
        }
    }

    // ---- card 1: LINKS (heading + arrow at the right edge, link rows below) ----
    Rectangle {
        id: linksCard
        x: _root._stripRight
        y: mapBurger.y + mapBurger.height + Math.round(8 * _root._u)
        width: Math.max(230, Math.round(260 * _root._u))
        height: linksColumn.implicitHeight + Math.round(16 * _root._u)
        radius: 12
        color: _cCard
        border.color: _cBorder
        border.width: 1
        z: 13
        visible: _root.linksOpen
        opacity: visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 120 } }

        // swallow clicks on the card body: without this they fall through to
        // linksScrim and closing the card looks like a mis-click
        MouseArea { anchors.fill: parent }

        Column {
            id: linksColumn
            x: Math.round(8 * _root._u)
            y: Math.round(8 * _root._u)
            width: parent.width - Math.round(16 * _root._u)
            spacing: Math.round(4 * _root._u)

            Item {
                width: parent.width
                height: Math.round(30 * _root._u)

                // whole heading is the expand toggle, not just the arrow
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: _root._linksExpanded = !_root._linksExpanded
                }

                Label {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("Links")
                    color: _root._cText
                    font.pixelSize: _root._fsM
                    font.bold: true
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.round(24 * _root._u)
                    height: width
                    radius: 6
                    color: arrowMouse.containsMouse ? _root._cHover : "transparent"

                    QGCColoredImage {
                        anchors.centerIn: parent
                        width: Math.round(11 * _root._u)
                        height: width
                        source: "/res/chevron-down.svg"
                        color: _root._cMuted
                        fillMode: Image.PreserveAspectFit
                        rotation: _root._linksExpanded ? 0 : -90
                        Behavior on rotation { NumberAnimation { duration: 150 } }
                    }

                    MouseArea {
                        id: arrowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: _root._linksExpanded = !_root._linksExpanded
                    }
                }
            }

            Repeater {
                model: _root._linkList

                delegate: Rectangle {
                    id: linkRow
                    readonly property bool connected: !!modelData.link
                    width: linksColumn.width
                    height: Math.round(34 * _root._u)
                    radius: 8
                    color: (rowMouse.containsMouse && !linkRow.connected) ? _root._cHover : "transparent"

                    Label {
                        anchors.left: parent.left
                        anchors.leftMargin: Math.round(10 * _root._u)
                        anchors.right: parent.right
                        anchors.rightMargin: Math.round(26 * _root._u)
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.name
                        color: _root._cText
                        font.pixelSize: _root._fsM
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        anchors.right: parent.right
                        anchors.rightMargin: Math.round(10 * _root._u)
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(6, Math.round(8 * _root._u))
                        height: width
                        radius: width / 2
                        color: linkRow.connected ? _root._cGood : "transparent"
                        border.color: linkRow.connected ? "transparent" : _root._cBorder
                        border.width: 1
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: !linkRow.connected
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            QGroundControl.linkManager.createConnectedLink(modelData)
                            mainWindow._customLinksOpen = false
                        }
                    }
                }
            }

            Label {
                width: parent.width
                text: qsTr("No links configured")
                color: _root._cMuted
                font.pixelSize: _root._fsS
                visible: _root._linkList.length === 0
            }
        }
    }

    // ---- card 2: AUTOCONNECT (opens from the arrow in the Links heading) ----
    Rectangle {
        id: autoConnectCard
        x: linksCard.x + linksCard.width + Math.round(8 * _root._u)
        y: linksCard.y
        width: Math.max(250, Math.round(300 * _root._u))
        height: autoColumn.implicitHeight + Math.round(16 * _root._u)
        radius: 12
        color: _cCard
        border.color: _cBorder
        border.width: 1
        z: 13
        visible: _root.linksOpen && _root._linksExpanded

        Column {
            id: autoColumn
            x: Math.round(8 * _root._u)
            y: Math.round(8 * _root._u)
            width: parent.width - Math.round(16 * _root._u)
            spacing: Math.round(8 * _root._u)

            Label {
                text: qsTr("AutoConnect")
                color: _root._cText
                font.pixelSize: _root._fsM
                font.bold: true
            }

            Loader {
                width: parent.width
                height: active ? item.implicitHeight : 0
                active: _root.linksOpen && _root._linksExpanded
                sourceComponent: Component {
            Grid {
                width: autoColumn.width
                columns: 2
                columnSpacing: Math.round(6 * _root._u)
                rowSpacing: Math.round(6 * _root._u)

                Repeater {
                    model: _root._autoConnectFacts

                    delegate: Rectangle {
                        readonly property real _cw: Math.round((autoColumn.width - Math.round(6 * _root._u)) / 2)
                        width: _cw
                        height: Math.round(34 * _root._u)
                        radius: 8
                        color: "transparent"
                        border.color: _root._cBorder
                        border.width: 1
                        visible: modelData.fact.visible

                        Label {
                            anchors.left: parent.left
                            anchors.leftMargin: Math.round(8 * _root._u)
                            anchors.right: acSlider.left
                            anchors.rightMargin: Math.round(4 * _root._u)
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.name
                            color: _root._cText
                            font.pixelSize: _root._fsS
                            elide: Text.ElideRight
                        }

                        FactCheckBoxSlider {
                            id: acSlider
                            anchors.right: parent.right
                            anchors.rightMargin: Math.round(4 * _root._u)
                            anchors.verticalCenter: parent.verticalCenter
                            fact: modelData.fact
                        }
                    }
                }
                }
            }
            }

            QGCButton {
                width: parent.width
                text: qsTr("Configure links")
                onClicked: {
                    mainWindow.showSettingsTool(qsTr("Comm Links"))
                    mainWindow._customLinksOpen = false
                }
            }
        }
    }

    // Floating menu box (opened by the burger chip): a content-height card on the
    // map, not a full-height left bar.
    Popup {
        id: drawer
        parent: Overlay.overlay
        x: Math.round(_root._stripRight)
        y: Math.round(_root._chipY + _root._chipH + Math.round(10 * _root._u))
        width: _sidebarW_Expanded

        readonly property real _itemH:  Math.max(38, Math.round(45 * _root._u))
        readonly property real _itemGap: Math.round(8 * _root._u)
        readonly property real _pad:    Math.round(12 * _root._u)
        readonly property int  _count:  4
        height: 2 * _pad + _count * _itemH + (_count - 1) * _itemGap

        modal: true            // the outside click only closes the menu
        dim: false             // map stays fully visible
        padding: 0
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 130 }
            NumberAnimation { property: "scale"; from: 0.97; to: 1; duration: 170; easing.type: Easing.OutCubic }
        }
        exit: Transition {
            NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 110 }
        }

        background: Rectangle {
            radius: 12
            color: _cCard
            border.color: _cBorder
            border.width: 1
        }

        contentItem: Item {

            // Navigation items: icon + name (no header, the box is content-height)
            Column {
                anchors.top: parent.top
                anchors.topMargin: drawer._pad
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                spacing: drawer._itemGap

                Repeater {
                    model: [
                        { text: "Plan Flight",    iconSource: "/qmlimages/PaperPlane.svg", page: "PlanView" },
                        { text: "Analyze Tools",  iconSource: "/qmlimages/Analyze.svg", page: "Analyzeview" },
                        { text: "Vehicle Config", iconSource: "/qmlimages/Gears.svg",   page: "VehicleSetupView" },
                        { text: "Settings",       iconSource: "/res/gear-white.svg",    page: "AppSettingsView" }
                    ]

                    delegate: Rectangle {
                        id: navItem
                        width: parent.width
                        height: drawer._itemH
                        radius: 10
                        color: navMouse.containsMouse ? _cHover : "transparent"
                        Behavior on color { ColorAnimation { duration: 120 } }

                        // Hover / press micro-interaction (scale from the left edge so
                        // the item grows into the panel, never toward the map).
                        scale: navMouse.pressed ? 0.98 : (navMouse.containsMouse ? 1.025 : 1.0)
                        transformOrigin: Item.Left
                        Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }

                        // Staggered entrance each time the slide-in menu opens.
                        opacity: drawer.opened ? 1.0 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 170 + index * 25; easing.type: Easing.OutCubic } }
                        transform: Translate {
                            y: drawer.opened ? 0 : 12
                            Behavior on y { NumberAnimation { duration: 210 + index * 25; easing.type: Easing.OutCubic } }
                        }

                        Rectangle {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            width: navMouse.containsMouse ? 3 : 0
                            height: parent.height * 0.55
                            radius: 2
                            color: _cText
                            Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                        }

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 14
                            spacing: 14

                            // Rounded icon badge (same style as the App Settings sidebar)
                            Rectangle {
                                readonly property real _tile: Math.max(28, Math.round(34 * _root._u))
                                width:          _tile
                                height:         _tile
                                radius:         Math.round(_tile * 0.24)
                                color:          "#6B7280"
                                scale:          navMouse.containsMouse ? 1.1 : 1.0
                                Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                                QGCColoredImage {
                                    anchors.centerIn:   parent
                                    source:             modelData.iconSource
                                    color:              "#FFFFFF"
                                    width:              parent.width  * 0.62
                                    height:             parent.height * 0.62
                                    sourceSize.height:  height
                                    fillMode:           Image.PreserveAspectFit
                                }
                            }

                            Text {
                                text: modelData.text
                                color: _cText
                                font.pixelSize: _fsM
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        MouseArea {
                            id: navMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                drawer.close()
                                if (modelData.page === "PlanView")               mainWindow.showPlanView()
                                else if (modelData.page === "Analyzeview")       mainWindow.showAnalyzeTool()
                                else if (modelData.page === "VehicleSetupView")  mainWindow.showVehicleConfig()
                                else if (modelData.page === "AppSettingsView")   mainWindow.showSettingsTool()
                            }
                        }
                    }
                }
            }
        }
    }


    // ══════════════════════════════════════
    // 4. FOOTER
    // ══════════════════════════════════════
    Rectangle {
        id: footer
        width:          Math.max(320, Math.round(_root.width * (_root._pageWide ? 0.42 : 0.30)))
        Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        height:         _root._footerH
        anchors.left:   parent.left
        anchors.leftMargin: 8
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 10
        color: _cCard
        radius: 12
        border.color: _boxBorder
        border.width: 1
        z: 5

        // Slide up / down when toggled from the bar button
        opacity: _root.footerOpen ? 1 : 0
        visible: opacity > 0.01
        transform: Translate {
            y: _root.footerOpen ? 0 : Math.round(height * 0.55)
            Behavior on y { NumberAnimation { duration: 190; easing.type: Easing.OutCubic } }
        }
        Behavior on opacity { NumberAnimation { duration: 190; easing.type: Easing.OutCubic } }


        property string _actionFeedback: _activeVehicle ? "Ready" : "Vehicle Disconnected"

        // Stops clicks and scrolling from reaching the map under the footer
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.AllButtons
            onWheel: (wheel) => { wheel.accepted = true }
        }

        // Drag handle on the top edge: drag up = taller, drag down = shorter, double-click = reset
        Item {
            id: resizeHandle
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 14
            z: 20

            Rectangle {
                anchors.centerIn: parent
                width: 56
                height: 4
                radius: 2
                color: (dragArea.containsMouse || dragArea.pressed) ? _cAccent : _cMuted
            }

            MouseArea {
                id: dragArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.SizeVerCursor

                property real _startY: 0
                property real _startExtra: 0

                onPressed: (mouse) => {
                    _startY = mapToItem(_root, mouse.x, mouse.y).y
                    _startExtra = _root._footerExtra
                }
                onPositionChanged: (mouse) => {
                    if (!pressed) return
                    var y = mapToItem(_root, mouse.x, mouse.y).y
                    var extra = _startExtra + (_startY - y)
                    _root._footerExtra = Math.max(0, Math.min(_root._footerMaxH - _root._footerBaseH, extra))
                }
                onReleased: flySidebarSettings.footerExtra = _root._footerExtra
                onDoubleClicked: {
                    _root._footerExtra = 0
                    flySidebarSettings.footerExtra = 0
                }
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 8

            // ══════════════════════════════════════════
            // LEFT: Recent Missions & Live Mission Info
            // ══════════════════════════════════════════
            Rectangle {
                id: missionCard
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: footer.width * 0.45
                color: _cPanel
                radius: 8
                border.color: _cBorder
                border.width: 1
                clip: true

                // 0 = default telemetry page, 1..6 = embedded pages
                property int _tab: 0
                // embedded pages need room: grow the sheet while one is open
                on_TabChanged: {
                    _root._pageWide = (_tab !== 0)
                    if (_tab === 0) {
                        _root._footerExtra = 0            // back to the compact sheet on Fly View
                    } else {
                        var autoH = Math.max(0, Math.min(_root._footerMaxH - _root._footerBaseH,
                                                        Math.round(_root.height * 0.50) - _root._footerBaseH))
                        _root._footerExtra = Math.max(_root._footerExtra, autoH)
                    }
                }
                readonly property var _tabs: [
                    { text: "Fly View",   key: "fly" },
                    { text: "Status",     key:"status"},
                    { text: "Remote ID",  key: "remoteid" },
                    { text: "Parameters", key: "params" },
                    { text: "Console",    key: "console" },
                    { text: "Analyze",    key: "analyze" },
                    { text: "Comm Links", key: "links" },
                    { text: "Missions",   key: "missions" }
                ]
                readonly property string _tabKey: _tabs[_tab].key

                function _pageComponent() {
                    switch (_tabKey) {
                    case "remoteid": return remoteIdComp
                    case "params":   return paramsComp
                    case "console":  return consoleComp
                    case "analyze":  return analyzeComp
                    case "links":    return linksComp
                    case "missions": return missionsComp
                    case "status":   return statusComp
                    }
                    return null
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 6

                    // ---- Tab bar (single scrollable row) ----
                    ListView {
                        id: tabStrip
                        readonly property real _tabH: Math.max(24, Math.round(28 * _root._u))
                        Layout.fillWidth: true
                        Layout.preferredHeight: _tabH + 8
                        orientation: ListView.Horizontal
                        spacing: 4
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        model: missionCard._tabs

                        WheelHandler {
                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                            onWheel: (event) => {
                                var d = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x
                                tabStrip.contentX = Math.max(0, Math.min(tabStrip.contentWidth - tabStrip.width, tabStrip.contentX - d))
                            }
                        }

                        ScrollBar.horizontal: ScrollBar { policy: ScrollBar.AsNeeded }

                        delegate: Rectangle {
                            readonly property bool _sel: index === missionCard._tab
                            width: tabText.implicitWidth + 24
                            height: tabStrip._tabH
                            radius: 6
                            color: _sel ? _cSel : (tabMouse.containsMouse ? _cHover : "transparent")
                            border.color: _cBorder
                            border.width: _sel ? 0 : 1

                            Behavior on color { ColorAnimation { duration: 120 } }

                            Label {
                                id: tabText
                                anchors.centerIn: parent
                                text: modelData.text
                                color: parent._sel ? _cText : _cMuted
                                font.pixelSize: _fsXS
                                font.weight: parent._sel ? Font.DemiBold : Font.Medium
                            }

                            MouseArea {
                                id: tabMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: missionCard._tab = index
                            }
                        }
                    }

                    // ---- Page area ----
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true

                        // DEFAULT PAGE: live telemetry tiles
                        GridLayout {
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            height: Math.min(parent.height, _root._footerBaseH - 42 - (tabStrip._tabH + 8))
                            visible: missionCard._tab === 0
                            columns: 3
                            columnSpacing: 8
                            rowSpacing: 8

                            Repeater {
                                model: [
                                    { label: "ALTITUDE (REL)", key: "alt",  color: _cAccent },
                                    { label: "CLIMB RATE",     key: "vs",   color: _cGood   },
                                    { label: "FLIGHT TIME",    key: "time", color: _cWarn   },
                                    { label: "ALTITUDE (MSL)", key: "msl",  color: _cAccent },
                                    { label: "GROUND SPEED",   key: "gs",   color: _cGood   },
                                    { label: "HOME DISTANCE",  key: "home", color: _cWarn   }
                                ]

                                delegate: Rectangle {
                                    property var _t: _root._tel(modelData.key)
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    Layout.minimumHeight: Math.round(40 * _root._u)
                                    radius: 8
                                    color: _cCard
                                    border.color: _cBorder
                                    border.width: 1

                                    // accent cap sits inside the padding so the corner radius can't clip it
                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.leftMargin: 10
                                        anchors.top: parent.top
                                        anchors.bottom: parent.bottom
                                        anchors.topMargin: 10
                                        anchors.bottomMargin: 10
                                        width: 3
                                        radius: 1.5
                                        opacity: _t.v === "--" ? 0.35 : 1
                                        color: modelData.color
                                    }

                                    Column {
                                        anchors.left: parent.left
                                        anchors.leftMargin: 20
                                        anchors.right: parent.right
                                        anchors.rightMargin: 8
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 1

                                        Label {
                                            width: parent.width
                                            elide: Text.ElideRight
                                            text: modelData.label
                                            color: _cMuted
                                            font.pixelSize: _fsXS
                                            font.letterSpacing: 0.6
                                        }
                                        Row {
                                            spacing: 4
                                            Label {
                                                text: _t.v
                                                color: _t.v === "--" ? _cPh : _cText
                                                font.pixelSize: _fsXL + 3
                                                font.weight: Font.DemiBold
                                            }
                                            Label {
                                                y: parent.height - height - 3
                                                text: _t.u
                                                color: _cMuted
                                                font.pixelSize: _fsS
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Label {
                            anchors.centerIn: parent
                            visible: (missionCard._tabKey === "params" || missionCard._tabKey === "status") && !_activeVehicle
                            text: missionCard._tabKey === "status" ? "Connect a vehicle to view status" : "Connect a vehicle to view parameters"
                            color: _cMuted
                            font.pixelSize: _fsM
                        }

                        Loader {
                            anchors.fill: parent
                            active: missionCard._tab > 0 && !((missionCard._tabKey === "params" || missionCard._tabKey === "status") && !_activeVehicle)
                            sourceComponent: missionCard._pageComponent()
                        }
                    }
                }

                // ---- Embedded pages (loaded only while their tab is open) ----
                Component { id: paramsComp;  ParameterEditor { } }
                Component {
                    id: statusComp

                    Flickable {
                        id: statusFlick
                        anchors.fill: parent
                        contentWidth: width
                        contentHeight: statusCol.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                        property bool _healthSupported: _activeVehicle ? _activeVehicle.healthAndArmingCheckReport.supported : false
                        property bool _armed:           _activeVehicle ? _activeVehicle.armed : false
                        property real _sp:              ScreenTools.defaultFontPixelWidth / 2

                        ColumnLayout {
                            id: statusCol
                            width: Math.min(statusFlick.width - 12, 620)
                            x: (statusFlick.width - width) / 2
                            spacing: 10

                            // Arm / Disarm (same rules as QGC's own drawer; press and hold = Force Arm)
                            QGCButton {
                                Layout.alignment: Qt.AlignLeft
                                enabled: statusFlick._armed || !statusFlick._healthSupported || _activeVehicle.healthAndArmingCheckReport.canArm
                                text: statusFlick._armed ? qsTr("Disarm") : (forceArm ? qsTr("Force Arm") : qsTr("Arm"))

                                property bool forceArm: false

                                onPressAndHold: forceArm = true
                                onClicked: {
                                    if (statusFlick._armed)  mainWindow.disarmVehicleRequest()
                                    else if (forceArm)       mainWindow.forceArmVehicleRequest()
                                    else                     mainWindow.armVehicleRequest()
                                    forceArm = false
                                }
                            }

                            SettingsGroupLayout {
                                Layout.fillWidth: true
                                heading: qsTr("Vehicle Messages")
                                visible: !vehicleMessageList.noMessages

                                VehicleMessageList { id: vehicleMessageList }
                            }

                            // Older autopilots (like your screenshot): sensor list
                            SettingsGroupLayout {
                                Layout.fillWidth: true
                                heading: qsTr("Sensor Status")
                                visible: !statusFlick._healthSupported

                                GridLayout {
                                    rowSpacing: statusFlick._sp
                                    columnSpacing: statusFlick._sp * 4
                                    rows: _activeVehicle ? _activeVehicle.sysStatusSensorInfo.sensorNames.length : 0
                                    flow: GridLayout.TopToBottom

                                    Repeater {
                                        model: _activeVehicle ? _activeVehicle.sysStatusSensorInfo.sensorNames : null
                                        QGCLabel { text: modelData }
                                    }
                                    Repeater {
                                        model: _activeVehicle ? _activeVehicle.sysStatusSensorInfo.sensorStatus : null
                                        QGCLabel {
                                            text: modelData
                                            color: modelData === "Normal" ? _cGood : (modelData === "Disabled" ? _cMuted : _cBad)
                                        }
                                    }
                                }
                            }

                            // Newer PX4: list of problems that stop arming
                            SettingsGroupLayout {
                                Layout.fillWidth: true
                                heading: qsTr("Overall Status")
                                visible: statusFlick._healthSupported && _activeVehicle.healthAndArmingCheckReport.problemsForCurrentMode.count > 0

                                Repeater {
                                    model: _activeVehicle ? _activeVehicle.healthAndArmingCheckReport.problemsForCurrentMode : null
                                    delegate: QGCLabel {
                                        Layout.fillWidth: true
                                        text: object.message
                                        textFormat: TextEdit.RichText
                                        wrapMode: Text.WordWrap
                                        color: object.severity == 'error' ? _cBad : (object.severity == 'warning' ? _cWarn : _cText)
                                    }
                                }
                            }
                        }
                    }
                }
                Component { id: consoleComp; Loader { source: "qrc:/qml/QGroundControl/AnalyzeView/MAVLinkConsole/MAVLinkConsolePage.qml" } }
                Component { id: analyzeComp; Loader { source: "qrc:/qml/QGroundControl/AnalyzeView/AnalyzeView.qml" } }
                Component {
                    id: remoteIdComp
                    AppSettings { Component.onCompleted: Qt.callLater(function() { showSettingsPage("Remote ID") }) }
                }
                Component {
                    id: linksComp
                    AppSettings { Component.onCompleted: Qt.callLater(function() { showSettingsPage("Comm Links") }) }
                }
                // Your original Saved Missions list, unchanged, now a tab
                Component {
                    id: missionsComp
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 6

                            // Top Title + Live Distance to Home / Climb Rate + Plan Button
                            RowLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: false
                                spacing: 10

                                Rectangle { width: 3; height: 16; radius: 2; color: _cText }

                                Label {
                                    text: "Saved Missions (" + missionFolderModel.count + ")"
                                    color: _cText
                                    font.weight: Font.DemiBold
                                    font.pixelSize: _fsM
                                }

                                // Live Distance to Home pill
                                Rectangle {
                                    color: _cCard
                                    radius: 4
                                    border.color: _cBorder
                                    Layout.preferredHeight: Math.round(22 * _root._u)
                                    Layout.preferredWidth: distLabel.implicitWidth + 14
                                    Label {
                                        id: distLabel
                                        anchors.centerIn: parent
                                        text: "Home: " + (_activeVehicle ? _root._fmt(_activeVehicle.distanceToHome, 1) : "--")
                                        color: _cSoft
                                        font.pixelSize: _fsS
                                    }
                                }

                                // Live Climb Rate pill
                                Rectangle {
                                    color: _cCard
                                    radius: 4
                                    border.color: _cBorder
                                    Layout.preferredHeight: Math.round(22 * _root._u)
                                    Layout.preferredWidth: vsLabel.implicitWidth + 14
                                    Label {
                                        id: vsLabel
                                        anchors.centerIn: parent
                                        text: "V/S: " + (_activeVehicle ? _root._fmt(_activeVehicle.climbRate, 1) : "--")
                                        color: _cSoft
                                        font.pixelSize: _fsS
                                    }
                                }

                                Item { Layout.fillWidth: true }

                                QGCButton {
                                    text: "Open Planner"
                                    onClicked: mainWindow.showPlanView()
                                }
                            }

                            // Table Header Row (column widths follow the card width)
                            RowLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: false
                                Label { text: "Mission Name";  color: _cMuted; font.pixelSize: _fsS; Layout.preferredWidth: (missionCard.width - 28) * 0.36 }
                                Label { text: "Date Modified"; color: _cMuted; font.pixelSize: _fsS; Layout.preferredWidth: (missionCard.width - 28) * 0.28 }
                                Label { text: "Size";          color: _cMuted; font.pixelSize: _fsS; Layout.preferredWidth: (missionCard.width - 28) * 0.14 }
                                Label { text: "Action";        color: _cMuted; font.pixelSize: _fsS; Layout.fillWidth: true }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 1
                                Layout.fillHeight: false
                                color: _cBorder
                            }

                            // Scrollable Mission File List
                            ListView {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                boundsBehavior: Flickable.StopAtBounds
                                spacing: 2
                                model: missionFolderModel

                                delegate: Rectangle {
                                    width: ListView.view.width
                                    height: Math.max(26, Math.round(28 * _root._u))
                                    radius: 4
                                    color: rowHover.containsMouse ? _cHover : "transparent"

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 4
                                        anchors.rightMargin: 4

                                        Label {
                                            text: fileBaseName
                                            color: _cText
                                            font.pixelSize: _fsM
                                            Layout.preferredWidth: (missionCard.width - 28) * 0.36
                                            elide: Text.ElideRight
                                        }
                                        Label {
                                            text: fileModified ? Qt.formatDateTime(fileModified, "yyyy-MM-dd hh:mm") : "--"
                                            color: _cSoft
                                            font.pixelSize: _fsM
                                            Layout.preferredWidth: (missionCard.width - 28) * 0.28
                                            elide: Text.ElideRight
                                        }
                                        Label {
                                            text: fileSize !== undefined ? (fileSize / 1024).toFixed(1) + " KB" : "--"
                                            color: _cMuted
                                            font.pixelSize: _fsS
                                            Layout.preferredWidth: (missionCard.width - 28) * 0.14
                                            elide: Text.ElideRight
                                        }
                                        Label {
                                            text: "Open in Plan →"
                                            color: _cAccent
                                            font.pixelSize: _fsS
                                            font.weight: Font.DemiBold
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                        }
                                    }

                                    MouseArea {
                                        id: rowHover
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: mainWindow.showPlanView()
                                    }
                                }

                                // Empty State when no .plan files exist yet
                                ColumnLayout {
                                    anchors.centerIn: parent
                                    visible: missionFolderModel.count === 0
                                    spacing: 6

                                    Label {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: "No saved .plan mission files found"
                                        color: _cMuted
                                        font.pixelSize: _fsM
                                    }
                                    QGCButton {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: "Create New Mission"
                                        onClicked: mainWindow.showPlanView()
                                    }
                                }
                            }
                        }
                }
            }





        }

        // Flight mode list (opens above the Flight Mode button)
        Popup {
            id: modePopup
            padding: 4
            modal: false
            closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

            background: Rectangle {
                color: _cCard
                border.color: _cAccent
                radius: 5
            }

            contentItem: ListView {
                implicitHeight: Math.min(contentHeight, 240)
                clip: true
                model: _activeVehicle ? _activeVehicle.flightModes : []

                delegate: Rectangle {
                    width: ListView.view.width
                    height: 30
                    radius: 3
                    color: modeMouse.containsMouse ? _cHover : "transparent"

                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 8
                        text: modelData
                        color: (_activeVehicle && modelData === _activeVehicle.flightMode) ? _cAccent : _cText
                        font.pixelSize: _fsM
                    }

                    MouseArea {
                        id: modeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            _activeVehicle.flightMode = modelData
                            footer._actionFeedback = "Mode changed to " + modelData
                            modePopup.close()
                        }
                    }
                }
            }
        }

        // Fixed FolderListModel with proper file:/// URL conversion for Windows & Linux
        FolderListModel {
            id: missionFolderModel
            folder: {
                var p = QGroundControl.settingsManager.appSettings.missionSavePath.replace(/\\/g, "/")
                return p.startsWith("/") ? ("file://" + p) : ("file:///" + p)
            }
            nameFilters: ["*.plan"]
            showDirs: false
            sortField: FolderListModel.Time
            sortReversed: true
        }
    }


    // ══════════════════════════════════════
    // 5. FLY VIEW SHEET + INSTRUMENTS DRAWER
    // ══════════════════════════════════════
    Settings {
        id: flySidebarSettings
        category: "FlyView/SidePanels"

        property bool footerOpen:  true
        property real footerExtra: 0
        property bool drawerOpen:  false
    }

    Component.onCompleted: {
        footerOpen   = flySidebarSettings.footerOpen
        _footerExtra = Math.max(0, Math.min(_footerMaxH - _footerBaseH, flySidebarSettings.footerExtra))
        instrumentsDrawer.open = flySidebarSettings.drawerOpen
    }

    // ---- instrument data helpers (shared by the drawer cards) ----
    QtObject {
        id: rightPanel

        readonly property bool _hasVehicle: !!_activeVehicle
        readonly property real _pitch: _activeVehicle ? _activeVehicle.pitch.rawValue : 0
        readonly property real _roll:  _activeVehicle ? _activeVehicle.roll.rawValue  : 0

        function _signed(v) {
            if (!_activeVehicle || isNaN(v)) return "--"
            return (v >= 0 ? "+" : "") + v.toFixed(1) + "°"
        }
        // one placeholder colour for every "--", semantic colour only for live values
        function _colorOf(t) { return t === "--" ? _cPh : _cText }
        function _readout(key) {
            switch (key) {
            case "pitch":   return _signed(_pitch)
            case "roll":    return _signed(_roll)
            case "heading": return _activeVehicle ? _heading.toFixed(0) + "°" : "--"
            }
            return "--"
        }
        function _batPct() {
            return (_battery && !isNaN(_battery.percentRemaining.value)) ? _battery.percentRemaining.value : NaN
        }
        function _batText(key) {
            var b = _battery
            if (!b) return "--"
            switch (key) {
            case "voltage": return isNaN(b.voltage.value) ? "--" : b.voltage.value.toFixed(1) + " V"
            case "current": return isNaN(b.current.value) ? "--" : b.current.value.toFixed(1) + " A"
            case "time":
                var t = b.timeRemainingStr
                if (t === undefined || t === null) return "--"
                var s = (t.valueString !== undefined) ? t.valueString : String(t)
                return s === "" ? "--" : s
            }
            return "--"
        }
        function _gpsText(key) {
            if (!_activeVehicle) return "--"
            switch (key) {
            case "sats": return String(_activeVehicle.gps.count.rawValue)
            case "fix":  return String(_activeVehicle.gps.lock.enumStringValue)
            case "hdop": return isNaN(_activeVehicle.gps.hdop.rawValue) ? "--" : _activeVehicle.gps.hdop.rawValue.toFixed(1)
            }
            return "--"
        }
        function _gpsColor(key) {
            if (!_activeVehicle) return _cPh
            if (key === "fix")  return _gpsText("fix").indexOf("3D") >= 0 ? _cGood : _cWarn
            if (key === "hdop") {
                var h = _activeVehicle.gps.hdop.rawValue
                return h <= 2 ? _cGood : (h <= 5 ? _cWarn : _cBad)
            }
            return _cText
        }
    }

    // ---- bottom-left sheet toggle ----
    Rectangle {
        id: footerToggle
        readonly property real _btn: Math.max(36, Math.round(40 * _u))
        width: _btn
        height: _btn
        x: 8
        y: _root.footerOpen
           ? Math.max(_root._chipY + _root._chipH + 8, _root.height - 10 - _root._footerH - height - 8)   // rides on top of the panel, never above the chips
           : (_root.height - height - 6)                                                          // docked in the bottom corner
        Behavior on y { NumberAnimation { duration: 190; easing.type: Easing.OutCubic } }
        radius: 10
        color: footerToggleMouse.pressed ? _cSel : (footerToggleMouse.containsMouse ? _cHover : _cPanel)
        border.width: 1
        border.color: _root.footerOpen ? _cText : _cBorder
        z: 9

        scale: footerToggleMouse.pressed ? 0.96 : (footerToggleMouse.containsMouse ? 1.03 : 1.0)
        Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 120 } }

        Rectangle {
            anchors.centerIn: parent
            width:  Math.round(parent.width * 0.44)
            height: Math.round(parent.height * 0.38)
            radius: 3
            color: "transparent"
            border.width: 1.5
            border.color: _cText

            Rectangle {
                x: 1
                y: Math.round(parent.height * 0.45)
                width: parent.width - 2
                height: 1.5
                color: _cText
            }
        }

        MouseArea {
            id: footerToggleMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                _root.footerOpen = !_root.footerOpen
                flySidebarSettings.footerOpen = _root.footerOpen
            }
        }
    }

    // ---- bottom-right: km scale beside the map zoom +/- buttons ----
    Rectangle {
        id: zoomMinus
        readonly property real _btn: Math.max(32, Math.round(_root._chipH * 0.86))
        width: _btn
        height: _btn
        anchors.right:       parent.right
        anchors.rightMargin: Math.round(16 * _root._u)
        anchors.bottom:      parent.bottom
        anchors.bottomMargin: Math.round(14 * _root._u)
        radius: 10
        color: zoomMinusMouse.pressed ? _cSel : (zoomMinusMouse.containsMouse ? _cHover : _cPanel)
        border.width: 1
        border.color: _cBorder
        scale: zoomMinusMouse.pressed ? 0.94 : (zoomMinusMouse.containsMouse ? 1.04 : 1.0)
        Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
        z: 9

        Label {
            anchors.centerIn: parent
            text: "-"
            color: _root._cText
            font.pixelSize: Math.round(_root._fsL * 1.15)
            font.bold: true
        }

        MouseArea {
            id: zoomMinusMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (_root.mapControl) _root.mapControl.zoomLevel -= 0.5
        }
    }

    Rectangle {
        id: zoomPlus
        width: zoomMinus.width
        height: zoomMinus.height
        anchors.right:          zoomMinus.left
        anchors.rightMargin:    Math.round(6 * _root._u)
        anchors.verticalCenter: zoomMinus.verticalCenter
        radius: 10
        color: zoomPlusMouse.pressed ? _cSel : (zoomPlusMouse.containsMouse ? _cHover : _cPanel)
        border.width: 1
        border.color: _cBorder
        scale: zoomPlusMouse.pressed ? 0.94 : (zoomPlusMouse.containsMouse ? 1.04 : 1.0)
        Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
        z: 9

        Label {
            anchors.centerIn: parent
            text: "+"
            color: _root._cText
            font.pixelSize: Math.round(_root._fsL * 1.15)
            font.bold: true
        }

        MouseArea {
            id: zoomPlusMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (_root.mapControl) _root.mapControl.zoomLevel += 0.5
        }
    }

    // the km scale sits at the bottom, just left of the zoom buttons
    MapScale {
        id: bottomScale
        mapControl:             _root.mapControl
        zoomButtonsVisible:     false
        buttonsOnLeft:          false
        anchors.right:          zoomPlus.left
        anchors.rightMargin:    Math.round(16 * _root._u)
        anchors.verticalCenter: zoomPlus.verticalCenter
        visible:                !ScreenTools.isTinyScreen && QGroundControl.corePlugin.options.flyView.showMapScale
        z: 9
    }
    // ---- dim behind the drawer (visual only: clicks pass through to the map) ----
    Rectangle {
        id: drawerScrim
        anchors.fill: parent
        z: 6
        color: "#000000"
        opacity: instrumentsDrawer.open ? 0.14 : 0
        visible: opacity > 0.001
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    }

    // ---- right-edge instrument drawer ----
    Rectangle {
        id: instrumentsDrawer
        property bool open: false
        property bool dragging: false
        property real dragWidth: 0

        readonly property real _pad:      Math.max(10, Math.round(12 * _u))
        readonly property real _gap:      Math.round(2 * _u)           // space between the panel box and the grey bar
        readonly property real _stripW:   Math.max(20, Math.round(22 * _u))
        readonly property real _openW:    Math.min(Math.max(240, Math.round(270 * _u)) + _gap, _root.width * 0.29)
        // height follows the cards so the content always fits (no scrolling);
        // capped to the window so it can never overflow the screen
        readonly property real _h:        Math.min(Math.round(_root.height * 0.92),
                                                   Math.round(drawerColumn.implicitHeight) + 2 * _pad + 6)
        readonly property real _headerH:  Math.max(38, Math.round(44 * _u))
        readonly property bool _expanded: width > _stripW + 4

        width: dragging ? dragWidth : (open ? _openW : _stripW)
        height: _h
        anchors.right: parent.right
        anchors.rightMargin: 0                                            // grey bar sits flush on the screen edge
        anchors.verticalCenter: parent.verticalCenter
        color: "transparent"
        clip: true
        z: 7

        Behavior on width {
            enabled: !instrumentsDrawer.dragging
            NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
        }

        // Panel: its own free-standing rounded box, detached from the grey bar.
        // Only exists while the drawer is open; closed = just the grey bar.
        Rectangle {
            anchors.top:    parent.top
            anchors.bottom: parent.bottom
            anchors.left:   parent.left
            anchors.right:  drawerGrip.left
            anchors.rightMargin: instrumentsDrawer._gap
            radius: 12
            color: _cCard
            border.color: _cBorder
            border.width: 1
            z: -1

            opacity: instrumentsDrawer._expanded ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        }

        // ---- body ----
        Item {
            id: drawerBody
            anchors.top:    parent.top
            anchors.left:   parent.left
            anchors.right:  drawerGrip.left
            anchors.bottom: parent.bottom
            anchors.leftMargin:   instrumentsDrawer._pad
            anchors.rightMargin:  instrumentsDrawer._pad + instrumentsDrawer._gap
            anchors.topMargin:    instrumentsDrawer._pad
            anchors.bottomMargin: instrumentsDrawer._pad
            visible: instrumentsDrawer._expanded
            clip: true

            Flickable {
                id: drawerFlick
                anchors.fill: parent
                contentWidth: width
                contentHeight: drawerColumn.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height + 1
                onContentHeightChanged: contentY = Math.min(contentY, Math.max(0, contentHeight - height))
                onVisibleChanged: if (visible) contentY = 0

                ColumnLayout {
                    id: drawerColumn
                    width: drawerFlick.width
                    spacing: 8

                    // ---- attitude (dial + heading, readouts underneath) ----
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: attitudeCol.implicitHeight + 24
                        radius: 10
                        color: _cCard
                        border.color: _cBorder
                        border.width: 1

                        ColumnLayout {
                            id: attitudeCol
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                Label {
                                    text: "Attitude"
                                    color: _cText
                                    font.pixelSize: _fsM
                                    font.weight: Font.DemiBold
                                }
                                Item { Layout.fillWidth: true }
                                Label {
                                    text: "ATT + HDG"
                                    color: _cMuted
                                    font.pixelSize: _fsXS
                                    font.letterSpacing: 1
                                }
                            }

                            Item {
                                id: attitudeHolder
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.round(150 * _u)

                                CustomAttitudeWidget {
                                    readonly property real _d: Math.max(60, Math.round(Math.min(attitudeHolder.width, attitudeHolder.height) - 4))
                                    anchors.centerIn: parent
                                    width: _d
                                    height: _d
                                    size: _d
                                    vehicle: _activeVehicle
                                    showHeading: false
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Repeater {
                                    model: [
                                        { label: "PITCH", key: "pitch" },
                                        { label: "ROLL",  key: "roll"  }
                                    ]

                                    delegate: Column {
                                        Layout.fillWidth: true
                                        spacing: 0

                                        Label {
                                            text: modelData.label
                                            color: _cMuted
                                            font.pixelSize: _fsXS
                                            font.letterSpacing: 1
                                        }
                                        Label {
                                            text: rightPanel._readout(modelData.key)
                                            color: rightPanel._colorOf(rightPanel._readout(modelData.key))
                                            font.pixelSize: _fsL
                                            font.weight: Font.DemiBold
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ---- compass ----
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: compassCol.implicitHeight + 24
                        radius: 10
                        color: _cCard
                        border.color: _cBorder
                        border.width: 1

                        ColumnLayout {
                            id: compassCol
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                Label {
                                    text: "Compass"
                                    color: _cText
                                    font.pixelSize: _fsM
                                    font.weight: Font.DemiBold
                                }
                                Item { Layout.fillWidth: true }
                                Label {
                                    text: _activeVehicle ? _root._heading.toFixed(0) + "°" : "--"
                                    color: _activeVehicle ? _cText : _cPh
                                    font.pixelSize: _fsS
                                    font.weight: Font.DemiBold
                                }
                            }

                            Item {
                                id: compassHolder
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.round(128 * _u)

                                Item {
                                    id: compassDial
                                    readonly property real _d: Math.max(90, Math.round(Math.min(compassHolder.width, compassHolder.height)))
                                    width: _d
                                    height: _d
                                    anchors.centerIn: parent

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: width / 2
                                        color: _cPanel
                                        border.color: _cBorder
                                        border.width: 1
                                    }

                                    // rotating rose
                                    Item {
                                        anchors.fill: parent
                                        rotation: -_root._heading

                                        Repeater {
                                            model: 36

                                            Item {
                                                anchors.fill: parent
                                                rotation: index * 10

                                                Rectangle {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    y: 6
                                                    width:  index % 9 === 0 ? 2 : 1
                                                    height: index % 9 === 0 ? 9 : 5
                                                    color:  index % 9 === 0 ? _cText : _cMuted
                                                }
                                            }
                                        }

                                        Label {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            y: Math.round(compassDial._d * 0.19)
                                            text: "N"
                                            color: _cBad
                                            font.pixelSize: _fsS
                                            font.weight: Font.Bold
                                        }
                                        Label {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            anchors.bottom: parent.bottom
                                            anchors.bottomMargin: Math.round(compassDial._d * 0.17)
                                            text: "S"
                                            color: _cSoft
                                            font.pixelSize: _fsXS
                                            font.weight: Font.DemiBold
                                        }
                                        Label {
                                            anchors.verticalCenter: parent.verticalCenter
                                            x: Math.round(compassDial._d * 0.16)
                                            text: "W"
                                            color: _cSoft
                                            font.pixelSize: _fsXS
                                            font.weight: Font.DemiBold
                                        }
                                        Label {
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.right: parent.right
                                            anchors.rightMargin: Math.round(compassDial._d * 0.16)
                                            text: "E"
                                            color: _cSoft
                                            font.pixelSize: _fsXS
                                            font.weight: Font.DemiBold
                                        }
                                    }

                                    // fixed heading pointer
                                    Rectangle {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        y: -2
                                        width: 2
                                        height: Math.round(compassDial._d * 0.11)
                                        radius: 1
                                        color: _cAccent
                                    }
                                }
                            }
                        }
                    }

                    // ---- battery ----
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: batteryCol.implicitHeight + 24
                        radius: 10
                        color: _cCard
                        border.color: _cBorder
                        border.width: 1

                        ColumnLayout {
                            id: batteryCol
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                Label {
                                    text: "Battery"
                                    color: _cText
                                    font.pixelSize: _fsM
                                    font.weight: Font.DemiBold
                                }
                                Item { Layout.fillWidth: true }
                                Label {
                                    text: isNaN(rightPanel._batPct()) ? "--" : rightPanel._batPct().toFixed(0) + "%"
                                    color: isNaN(rightPanel._batPct()) ? _cPh
                                           : (rightPanel._batPct() > 50 ? _cGood : (rightPanel._batPct() > 20 ? _cWarn : _cBad))
                                    font.pixelSize: _fsXL
                                    font.weight: Font.DemiBold
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 5
                                radius: 2.5
                                color: _cLine

                                Rectangle {
                                    height: parent.height
                                    radius: 2.5
                                    width: isNaN(rightPanel._batPct()) ? 0
                                           : parent.width * Math.max(0, Math.min(100, rightPanel._batPct())) / 100
                                    color: rightPanel._batPct() > 50 ? _cGood : (rightPanel._batPct() > 20 ? _cWarn : _cBad)
                                }
                            }

                            Repeater {
                                model: [
                                    { label: "Voltage",        key: "voltage" },
                                    { label: "Current",        key: "current" },
                                    { label: "Est. time left", key: "time"    }
                                ]

                                delegate: RowLayout {
                                    Layout.fillWidth: true
                                    Label { text: modelData.label; color: _cMuted; font.pixelSize: _fsS }
                                    Item { Layout.fillWidth: true }
                                    Label {
                                        text: rightPanel._batText(modelData.key)
                                        color: rightPanel._colorOf(rightPanel._batText(modelData.key))
                                        font.pixelSize: _fsS
                                        font.weight: Font.DemiBold
                                    }
                                }
                            }

                            Item { Layout.fillHeight: true }
                        }
                    }

                    // ---- gps ----
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: gpsCol.implicitHeight + 24
                        radius: 10
                        color: _cCard
                        border.color: _cBorder
                        border.width: 1

                        ColumnLayout {
                            id: gpsCol
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                Label {
                                    text: "GPS"
                                    color: _cText
                                    font.pixelSize: _fsM
                                    font.weight: Font.DemiBold
                                }
                                Item { Layout.fillWidth: true }
                                Label {
                                    text: rightPanel._gpsText("fix")
                                    color: rightPanel._gpsColor("fix")
                                    font.pixelSize: _fsS
                                    font.weight: Font.DemiBold
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Repeater {
                                    model: [
                                        { label: "SAT",  key: "sats" },
                                        { label: "HDOP", key: "hdop" }
                                    ]

                                    delegate: Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: Math.round(44 * _u)
                                        radius: 8
                                        color: _cPanel

                                        ColumnLayout {
                                            anchors.fill: parent
                                            anchors.margins: 6
                                            spacing: 0

                                            Label {
                                                text: modelData.label
                                                color: _cMuted
                                                font.pixelSize: _fsXS
                                                font.letterSpacing: 1
                                            }
                                            Label {
                                                text: rightPanel._gpsText(modelData.key)
                                                color: rightPanel._gpsColor(modelData.key)
                                                font.pixelSize: _fsL
                                                font.weight: Font.DemiBold
                                            }
                                        }
                                    }
                                }
                            }

                            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: _cBorder }

                            RowLayout {
                                Layout.fillWidth: true
                                Label { text: "LAT"; color: _cMuted; font.pixelSize: _fsXS; font.letterSpacing: 1 }
                                Item { Layout.fillWidth: true }
                                Label { text: _root._statusValue("lat"); color: rightPanel._colorOf(_root._statusValue("lat")); font.pixelSize: _fsS; font.family: "Consolas" }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Label { text: "LON"; color: _cMuted; font.pixelSize: _fsXS; font.letterSpacing: 1 }
                                Item { Layout.fillWidth: true }
                                Label { text: _root._statusValue("lon"); color: rightPanel._colorOf(_root._statusValue("lon")); font.pixelSize: _fsS; font.family: "Consolas" }
                            }

                            Item { Layout.fillHeight: true }
                        }
                    }
                }

                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AlwaysOff }
            }
        }

        // ---- grip on the right edge ----
        Rectangle {
            id: drawerGrip
            anchors.right:  parent.right
            anchors.top:    parent.top
            anchors.bottom: parent.bottom
            width: instrumentsDrawer._stripW
            color: "transparent"

            // one grip pill: chevron + drag dots (the rotated label was a third, redundant affordance)
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                anchors.rightMargin: 3
                width: Math.round(16 * _u)
                height: Math.round(104 * _u)
                radius: width / 2
                color: gripMouse.containsMouse ? _cHover : _cLine
                border.color: _cBorder
                border.width: 1

                Behavior on color { ColorAnimation { duration: 120 } }

                Column {
                    anchors.centerIn: parent
                    spacing: 6

                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: instrumentsDrawer.open ? "›" : "‹"
                        color: _cAccent
                        font.pixelSize: Math.round(15 * _u)
                        font.weight: Font.Bold
                    }

                    Repeater {
                        model: 3
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 2
                            height: 2
                            radius: 1
                            color: _cMuted
                        }
                    }
                }
            }

            MouseArea {
                id: gripMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor

                property real _startX: 0
                property real _startW: 0
                property bool _moved:  false

                onPressed: (mouse) => {
                    _startX = mapToItem(_root, mouse.x, mouse.y).x
                    _startW = instrumentsDrawer.width
                    _moved  = false
                }
                onPositionChanged: (mouse) => {
                    if (!pressed) return
                    var x = mapToItem(_root, mouse.x, mouse.y).x
                    var d = _startX - x
                    if (Math.abs(d) > 4) {
                        _moved = true
                        instrumentsDrawer.dragging = true
                        instrumentsDrawer.dragWidth = Math.max(instrumentsDrawer._stripW,
                                                        Math.min(instrumentsDrawer._openW, _startW + d))
                    }
                }
                onReleased: {
                    if (!_moved) {
                        instrumentsDrawer.open = !instrumentsDrawer.open
                    } else {
                        instrumentsDrawer.open = instrumentsDrawer.dragWidth > (instrumentsDrawer._stripW + instrumentsDrawer._openW) * 0.5
                    }
                    instrumentsDrawer.dragging = false
                    flySidebarSettings.drawerOpen = instrumentsDrawer.open
                }
            }
        }
    }
}
