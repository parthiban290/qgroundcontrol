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
import QtQuick.Dialogs
import QtLocation
import QtPositioning
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import QtQuick.Window

import QGroundControl
import QGroundControl.FlightMap
import QGroundControl.ScreenTools
import QGroundControl.Controls
import QGroundControl.FactSystem
import QGroundControl.FactControls
import QGroundControl.Palette
import QGroundControl.Controllers
import QGroundControl.ShapeFileHelper
import QGroundControl.FlightDisplay
import QGroundControl.UTMSP


Item {
    id: _root

    property bool planControlColapsed: false

    readonly property int   _decimalPlaces:             8
    readonly property real  _margin:                    ScreenTools.defaultFontPixelHeight * 0.5
    readonly property real  _toolsMargin:               ScreenTools.defaultFontPixelWidth * 0.75
    readonly property real  _radius:                    ScreenTools.defaultFontPixelWidth  * 0.5
    readonly property real  _rightPanelWidth: Math.max(200, Math.min(width * 0.145, 236))
    readonly property var   _defaultVehicleCoordinate:  QtPositioning.coordinate(37.803784, -122.462276)
    readonly property bool  _waypointsOnlyMode:         QGroundControl.corePlugin.options.missionWaypointsOnly

    property var    _planMasterController:              planMasterController
    property var    _missionController:                 _planMasterController.missionController
    property var    _geoFenceController:                _planMasterController.geoFenceController
    property var    _rallyPointController:              _planMasterController.rallyPointController
    property var    _visualItems:                       _missionController.visualItems
    property bool   _lightWidgetBorders:                editorMap.isSatelliteMap
    property bool   _addROIOnClick:                     false
    property bool   _singleComplexItem:                 _missionController.complexMissionItemNames.length === 1
     property int    _editingLayer:                      {if(!_utmspEnabled){layerTabBar.currentIndex ? _layers[layerTabBar.currentIndex] : _layerMission}else{layerTabBarUTMSP.currentIndex ? _layersUTMSP[layerTabBarUTMSP.currentIndex] : _layerMission}}
    property int    _toolStripBottom:                   toolStrip.height + toolStrip.y
    property var    _appSettings:                       QGroundControl.settingsManager.appSettings
    property var    _planViewSettings:                  QGroundControl.settingsManager.planViewSettings
    property bool   _promptForPlanUsageShowing:         false
    property bool   _utmspEnabled:                      QGroundControl.utmspSupported
    property bool   _resetGeofencePolygon:              false   //Reset the Geofence Polygon
    property var    _vehicleID
    property bool   _triggerSubmit
    property bool   _menuOpen:                          false

    // Theme tokens matching FlyViewCustomLayer.qml (responsive scale + card palette)
    readonly property real  _u: Math.max(0.7, Math.min(1.4, Math.min(width / 1920, height / 1080)))
    readonly property bool  _light: qgcPal.globalTheme === QGCPalette.Light
    readonly property color _cPanel:  _light ? "#ECEDF0" : "#404040"
    readonly property color _cCard:   _light ? "#FFFFFF" : "#202020"
    readonly property color _cBorder: _light ? "#D6D7DC" : "#606060"
    readonly property color _cHover:  _light ? "#E0E1E5" : "#222D3A"
    readonly property color _cSel:    _light ? "#D1D2D8" : "#2E3B4B"
    readonly property color _cLine:   _light ? "#CDCED4" : "#404040"
    readonly property color _cText:   _light ? "#1F2328" : "#E6EAF0"
    readonly property color _cMuted:  _light ? "#6B7280" : "#A0A0A0"
    readonly property color _cAccent: _light ? "#1F7AFF" : "#4DA3FF"
    readonly property color _cGood:   _light ? "#1E9E6E" : "#27BF89"
    readonly property color _cWarn:   _light ? "#C9821A" : "#F7B24A"
    readonly property color _cBad:    _light ? "#D0342C" : "#E1544C"
    property bool   _resetRegisterFlightPlan

    readonly property var       _layers:                    [_layerMission, _layerGeoFence, _layerRallyPoints]
    readonly property var       _layersUTMSP:               [_layerMission, _layerRallyPoints, _layerUTMSP] //Adds additional UTMSP layer

    readonly property int       _layerMission:              1
    readonly property int       _layerGeoFence:             2
    readonly property int       _layerRallyPoints:          3
    readonly property int       _layerUTMSP:                4 // Additional Tab button when UTMSP is enabled
    readonly property string    _armedVehicleUploadPrompt:  qsTr("Vehicle is currently armed. Do you want to upload the mission to the vehicle?")


    function mapCenter() {
        var coordinate = editorMap.center
        coordinate.latitude  = coordinate.latitude.toFixed(_decimalPlaces)
        coordinate.longitude = coordinate.longitude.toFixed(_decimalPlaces)
        coordinate.altitude  = coordinate.altitude.toFixed(_decimalPlaces)
        return coordinate
    }

    property bool _firstMissionLoadComplete:    false
    property bool _firstFenceLoadComplete:      false
    property bool _firstRallyLoadComplete:      false
    property bool _firstLoadComplete:           false

    MapFitFunctions {
        id:                         mapFitFunctions  // The name for this id cannot be changed without breaking references outside of this code. Beware!
        map:                        editorMap
        usePlannedHomePosition:     true
        planMasterController:       _planMasterController
    }

    onVisibleChanged: {
        if(visible) {
            editorMap.zoomLevel = QGroundControl.flightMapZoom
            editorMap.center    = QGroundControl.flightMapPosition
            _menuOpen = false
            toolStrip._dropPanel.hide()
        }
    }

    Connections {
        target: _appSettings ? _appSettings.defaultMissionItemAltitude : null
        function onRawValueChanged() {
            if (_visualItems.count > 1) {
                mainWindow.showMessageDialog(qsTr("Apply new altitude"),
                                             qsTr("You have changed the default altitude for mission items. Would you like to apply that altitude to all the items in the current mission?"),
                                             Dialog.Yes | Dialog.No,
                                             function() { _missionController.applyDefaultMissionAltitude() })
            }
        }
    }

    Component {
        id: promptForPlanUsageOnVehicleChangePopupComponent
        QGCPopupDialog {
            title:      _planMasterController.managerVehicle.isOfflineEditingVehicle ? qsTr("Plan View - Vehicle Disconnected") : qsTr("Plan View - Vehicle Changed")
            buttons:    Dialog.NoButton

            ColumnLayout {
                QGCLabel {
                    Layout.maximumWidth:    parent.width
                    wrapMode:               QGCLabel.WordWrap
                    text:                   _planMasterController.managerVehicle.isOfflineEditingVehicle ?
                                                qsTr("The vehicle associated with the plan in the Plan View is no longer available. What would you like to do with that plan?") :
                                                qsTr("The plan being worked on in the Plan View is not from the current vehicle. What would you like to do with that plan?")
                }

                QGCButton {
                    settingsStyleOverride: true
                    showBorder:           false
                    Layout.fillWidth:   true
                    text:               _planMasterController.dirty ?
                                            (_planMasterController.managerVehicle.isOfflineEditingVehicle ?
                                                 qsTr("Discard Unsaved Changes") :
                                                 qsTr("Discard Unsaved Changes, Load New Plan From Vehicle")) :
                                            qsTr("Load New Plan From Vehicle")
                    onClicked: {
                        _planMasterController.showPlanFromManagerVehicle()
                        _promptForPlanUsageShowing = false
                        close();
                    }
                }

                QGCButton {
                    settingsStyleOverride: true
                    showBorder:           false
                    Layout.fillWidth:   true
                    text:               _planMasterController.managerVehicle.isOfflineEditingVehicle ?
                                            qsTr("Keep Current Plan") :
                                            qsTr("Keep Current Plan, Don't Update From Vehicle")
                    onClicked: {
                        if (!_planMasterController.managerVehicle.isOfflineEditingVehicle) {
                            _planMasterController.dirty = true
                        }
                        _promptForPlanUsageShowing = false
                        close()
                    }
                }
            }
        }
    }

    PlanMasterController {
        id:         planMasterController
        flyView:    false

        Component.onCompleted: {
            _planMasterController.start()
            _missionController.setCurrentPlanViewSeqNum(0, true)
        }

        onPromptForPlanUsageOnVehicleChange: {
            if (!_promptForPlanUsageShowing) {
                _promptForPlanUsageShowing = true
                promptForPlanUsageOnVehicleChangePopupComponent.createObject(mainWindow).open()
            }
        }

        function waitingOnIncompleteDataMessage(save) {
            var saveOrUpload = save ? qsTr("Save") : qsTr("Upload")
            mainWindow.showMessageDialog(qsTr("Unable to %1").arg(saveOrUpload), qsTr("Plan has incomplete items. Complete all items and %1 again.").arg(saveOrUpload))
        }

        function waitingOnTerrainDataMessage(save) {
            var saveOrUpload = save ? qsTr("Save") : qsTr("Upload")
            mainWindow.showMessageDialog(qsTr("Unable to %1").arg(saveOrUpload), qsTr("Plan is waiting on terrain data from server for correct altitude values."))
        }

        function checkReadyForSaveUpload(save) {
            if (readyForSaveState() == VisualMissionItem.NotReadyForSaveData) {
                waitingOnIncompleteDataMessage(save)
                return false
            } else if (readyForSaveState() == VisualMissionItem.NotReadyForSaveTerrain) {
                waitingOnTerrainDataMessage(save)
                return false
            }
            return true
        }

        function upload() {
            if (!checkReadyForSaveUpload(false /* save */)) {
                return
            }
            switch (_missionController.sendToVehiclePreCheck()) {
                case MissionController.SendToVehiclePreCheckStateOk:
                    sendToVehicle()
                    break
                case MissionController.SendToVehiclePreCheckStateActiveMission:
                    mainWindow.showMessageDialog(qsTr("Send To Vehicle"), qsTr("Current mission must be paused prior to uploading a new Plan"))
                    break
                case MissionController.SendToVehiclePreCheckStateFirwmareVehicleMismatch:
                    mainWindow.showMessageDialog(qsTr("Plan Upload"),
                                                 qsTr("This Plan was created for a different firmware or vehicle type than the firmware/vehicle type of vehicle you are uploading to. " +
                                                      "This can lead to errors or incorrect behavior. " +
                                                      "It is recommended to recreate the Plan for the correct firmware/vehicle type.\n\n" +
                                                      "Click 'Ok' to upload the Plan anyway."),
                                                 Dialog.Ok | Dialog.Cancel,
                                                 function() { _planMasterController.sendToVehicle() })
                    break
            }
        }

        function loadFromSelectedFile() {
            fileDialog.title =          qsTr("Select Plan File")
            fileDialog.planFiles =      true
            fileDialog.nameFilters =    _planMasterController.loadNameFilters
            fileDialog.openForLoad()
        }

        function saveToSelectedFile() {
            if (!checkReadyForSaveUpload(true /* save */)) {
                return
            }
            fileDialog.title =          qsTr("Save Plan")
            fileDialog.planFiles =      true
            fileDialog.nameFilters =    _planMasterController.saveNameFilters
            fileDialog.openForSave()
        }

        function fitViewportToItems() {
            mapFitFunctions.fitMapViewportToMissionItems()
        }

        function saveKmlToSelectedFile() {
            if (!checkReadyForSaveUpload(true /* save */)) {
                return
            }
            fileDialog.title =          qsTr("Save KML")
            fileDialog.planFiles =      false
            fileDialog.nameFilters =    ShapeFileHelper.fileDialogKMLFilters
            fileDialog.openForSave()
        }
    }

    Connections {
        target: _missionController

        function onNewItemsFromVehicle() {
            if (_visualItems && _visualItems.count !== 1) {
                mapFitFunctions.fitMapViewportToMissionItems()
            }
            _missionController.setCurrentPlanViewSeqNum(0, true)
        }
    }

    function insertSimpleItemAfterCurrent(coordinate) {
        var nextIndex = _missionController.currentPlanViewVIIndex + 1
        _missionController.insertSimpleMissionItem(coordinate, nextIndex, true /* makeCurrentItem */)
    }

    function insertROIAfterCurrent(coordinate) {
        var nextIndex = _missionController.currentPlanViewVIIndex + 1
        _missionController.insertROIMissionItem(coordinate, nextIndex, true /* makeCurrentItem */)
    }

    function insertCancelROIAfterCurrent() {
        var nextIndex = _missionController.currentPlanViewVIIndex + 1
        _missionController.insertCancelROIMissionItem(nextIndex, true /* makeCurrentItem */)
    }

    function insertComplexItemAfterCurrent(complexItemName) {
        var nextIndex = _missionController.currentPlanViewVIIndex + 1
        _missionController.insertComplexMissionItem(complexItemName, mapCenter(), nextIndex, true /* makeCurrentItem */)
    }

    function insertTakeoffItemAfterCurrent() {
        var nextIndex = _missionController.currentPlanViewVIIndex + 1
        _missionController.insertTakeoffItem(mapCenter(), nextIndex, true /* makeCurrentItem */)
    }

    function insertLandItemAfterCurrent() {
        var nextIndex = _missionController.currentPlanViewVIIndex + 1
        _missionController.insertLandItem(mapCenter(), nextIndex, true /* makeCurrentItem */)
    }


    function selectNextNotReady() {
        var foundCurrent = false
        for (var i=0; i<_missionController.visualItems.count; i++) {
            var vmi = _missionController.visualItems.get(i)
            if (vmi.readyForSaveState === VisualMissionItem.NotReadyForSaveData) {
                _missionController.setCurrentPlanViewSeqNum(vmi.sequenceNumber, true)
                break
            }
        }
    }

    QGCFileDialog {
        id:             fileDialog
        folder:         _appSettings ? _appSettings.missionSavePath : ""

        property bool planFiles: true    ///< true: working with plan files, false: working with kml file

        onAcceptedForSave: (file) => {
            if (planFiles) {
                _planMasterController.saveToFile(file)
            } else {
                _planMasterController.saveToKml(file)
            }
            close()
        }

        onAcceptedForLoad: (file) => {
            _planMasterController.loadFromFile(file)
            _planMasterController.fitViewportToItems()
            _missionController.setCurrentPlanViewSeqNum(0, true)
            close()
        }
    }

    PlanViewToolBar {
        id:                     planToolBar
        planMasterController:   _planMasterController
        visible:                false   // top bar removed per design
    }

    // Exit Plan pill (top-left) - leaves Plan view and returns to Fly view
    Rectangle {
        id:                 exitPlanButton
        anchors.left:       parent.left
        anchors.top:        parent.top
        anchors.leftMargin: Math.round(16 * _u)
        anchors.topMargin:  Math.round(16 * _u)
        width:              exitRow.implicitWidth + Math.round(36 * _u)
        height:             Math.max(32, Math.round(42 * _u))
        radius:             Math.round(12 * _u)
        color:              _cCard
        border.width:       1
        border.color:       _cBorder
        z:                  QGroundControl.zOrderWidgets + 10

        Row {
            id:               exitRow
            anchors.centerIn: parent
            spacing:          Math.round(8 * _u)

            QGCLabel {
                text:                   "\u2039"
                color:                  _cText
                font.pixelSize:         Math.round(20 * _u)
                anchors.verticalCenter: parent.verticalCenter
            }

            QGCLabel {
                text:                   qsTr("Exit Plan")
                color:                  _cText
                font.pixelSize:         Math.round(14 * _u)
                font.weight:            Font.Medium
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        MouseArea {
            anchors.fill:       parent
            onClicked:          mainWindow.showFlyView()
        }
    }

    // Hamburger menu button (top-left, next to Exit Plan) toggles the plan tools strip
    Rectangle {
        id:                 menuButton
        anchors.left:       exitPlanButton.right
        anchors.leftMargin: Math.round(8 * _u)
        anchors.top:        exitPlanButton.top
        width:              exitPlanButton.height
        height:             exitPlanButton.height
        radius:             Math.round(12 * _u)
        color:              _menuOpen ? _cHover : _cCard
        border.width:       1
        border.color:       _cBorder
        z:                  QGroundControl.zOrderWidgets + 10

        Column {
            anchors.centerIn: parent
            spacing:          Math.round(3 * _u)

            Repeater {
                model: 3

                Rectangle {
                    width:  Math.round(16 * _u)
                    height: Math.max(2, Math.round(2 * _u))
                    radius: height / 2
                    color:  _cText
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: {
                if (_menuOpen) {
                    toolStrip._dropPanel.hide()
                    rightPanel.visible = false
                }
                _menuOpen = !_menuOpen
            }
        }
    }

    Item {
        id:             panel
        anchors.left:   parent.left
        anchors.right:  parent.right
        anchors.top:    parent.top
        anchors.bottom: parent.bottom

        // the map fills the plan page edge to edge - no inset, no radius, no outline
        Rectangle {
            id:             mapCard
            anchors.fill:   parent
            color:          "transparent"

            FlightMap {
                id:                         editorMap
                anchors.fill:               parent
                mapName:                    "MissionEditor"
                allowGCSLocationCenter:     true
                allowVehicleLocationCenter: true
                planView:                   true

                zoomLevel:                  QGroundControl.flightMapZoom
                center:                     QGroundControl.flightMapPosition

                // This is the center rectangle of the map which is not obscured by tools
                property rect centerViewport:   Qt.rect(_leftToolWidth + _margin,  _margin, editorMap.width - _leftToolWidth - _rightToolWidth - (_margin * 2), (terrainStatus.visible ? terrainStatus.y : height - _margin) - _margin)

                property real _leftToolWidth:       toolStrip.visible ? toolStrip.x + toolStrip.width : 0
                property real _rightToolWidth:      rightPanel.width + rightPanel.anchors.rightMargin
                property real _nonInteractiveOpacity:  0.5

                // Initial map position duplicates Fly view position
                Component.onCompleted: editorMap.center = QGroundControl.flightMapPosition

                QGCMapPalette { id: mapPal; lightColors: editorMap.isSatelliteMap }

                onZoomLevelChanged: {
                    QGroundControl.flightMapZoom = editorMap.zoomLevel
                }
                onCenterChanged: {
                    QGroundControl.flightMapPosition = editorMap.center
                }

                onMapClicked: (mouse) => {
                    // Take focus to close any previous editing
                    editorMap.focus = true
                    if (!mainWindow.allowViewSwitch()) {
                        return
                    }
                    var coordinate = editorMap.toCoordinate(Qt.point(mouse.x, mouse.y), false /* clipToViewPort */)
                    coordinate.latitude = coordinate.latitude.toFixed(_decimalPlaces)
                    coordinate.longitude = coordinate.longitude.toFixed(_decimalPlaces)
                    coordinate.altitude = coordinate.altitude.toFixed(_decimalPlaces)
                    if(_utmspEnabled){
                        QGroundControl.utmspManager.utmspVehicle.updateLastCoordinates(coordinate.latitude, coordinate.longitude)
                    }

                    switch (_editingLayer) {
                    case _layerMission:
                        if (addWaypointRallyPointAction.checked) {
                            insertSimpleItemAfterCurrent(coordinate)
                        } else if (_addROIOnClick) {
                            insertROIAfterCurrent(coordinate)
                            _addROIOnClick = false
                        }

                        break
                    case _layerRallyPoints:
                        if (_rallyPointController.supported && addWaypointRallyPointAction.checked) {
                            _rallyPointController.addPoint(coordinate)
                        }
                        break

                    case _layerUTMSP:
                        if (addWaypointRallyPointAction.checked) {
                            insertSimpleItemAfterCurrent(coordinate)
                        } else if (_addROIOnClick) {
                            insertROIAfterCurrent(coordinate)
                            _addROIOnClick = false
                        }
                        break
                    }
                }

                // Add the mission item visuals to the map
                Repeater {
                    model: _missionController.visualItems
                    delegate: MissionItemMapVisual {
                        map:         editorMap
                        opacity:     _editingLayer == _layerMission || _editingLayer == _layerUTMSP ? 1 : editorMap._nonInteractiveOpacity
                        interactive: _editingLayer == _layerMission || _editingLayer == _layerUTMSP
                        vehicle:     _planMasterController.controllerVehicle
                        onClicked:   (sequenceNumber) => { _missionController.setCurrentPlanViewSeqNum(sequenceNumber, false) }
                    }
                }

                // Add lines between waypoints
                MissionLineView {
                    showSpecialVisual:  _missionController.isROIBeginCurrentItem
                    model:              _missionController.simpleFlightPathSegments
                    opacity:            _editingLayer == _layerMission ||  _editingLayer == _layerUTMSP  ? 1 : editorMap._nonInteractiveOpacity
                }

                // Direction arrows in waypoint lines
                MapItemView {
                    model: _editingLayer == _layerMission ||_editingLayer == _layerUTMSP ? _missionController.directionArrows : undefined

                    delegate: MapLineArrow {
                        fromCoord:      object ? object.coordinate1 : undefined
                        toCoord:        object ? object.coordinate2 : undefined
                        arrowPosition:  3
                        z:              QGroundControl.zOrderWaypointLines + 1
                    }
                }

                // Incomplete segment lines
                MapItemView {
                    model: _missionController.incompleteComplexItemLines

                    delegate: MapPolyline {
                        path:       [ object.coordinate1, object.coordinate2 ]
                        line.width: 1
                        line.color: "red"
                        z:          QGroundControl.zOrderWaypointLines
                        opacity:    _editingLayer == _layerMission ? 1 : editorMap._nonInteractiveOpacity
                    }
                }

                // UI for splitting the current segment
                MapQuickItem {
                    id:             splitSegmentItem
                    anchorPoint.x:  sourceItem.width / 2
                    anchorPoint.y:  sourceItem.height / 2
                    z:              QGroundControl.zOrderWaypointLines + 1
                    visible:        _editingLayer == _layerMission ||  _editingLayer == _layerUTMSP

                    sourceItem: SplitIndicator {
                        onClicked:  _missionController.insertSimpleMissionItem(splitSegmentItem.coordinate,
                                                                               _missionController.currentPlanViewVIIndex,
                                                                               true /* makeCurrentItem */)
                    }

                    function _updateSplitCoord() {
                        if (_missionController.splitSegment) {
                            var distance = _missionController.splitSegment.coordinate1.distanceTo(_missionController.splitSegment.coordinate2)
                            var azimuth = _missionController.splitSegment.coordinate1.azimuthTo(_missionController.splitSegment.coordinate2)
                            splitSegmentItem.coordinate = _missionController.splitSegment.coordinate1.atDistanceAndAzimuth(distance / 2, azimuth)
                        } else {
                            coordinate = QtPositioning.coordinate()
                        }
                    }

                    Connections {
                        target:                 _missionController
                        function onSplitSegmentChanged()  { splitSegmentItem._updateSplitCoord() }
                    }

                    Connections {
                        target:                 _missionController.splitSegment
                        function onCoordinate1Changed()   { splitSegmentItem._updateSplitCoord() }
                        function onCoordinate2Changed()   { splitSegmentItem._updateSplitCoord() }
                    }
                }

                // Add the vehicles to the map
                MapItemView {
                    model: QGroundControl.multiVehicleManager.vehicles
                    delegate: VehicleMapItem {
                        vehicle:        object
                        coordinate:     object.coordinate
                        map:            editorMap
                        size:           ScreenTools.defaultFontPixelHeight * 3
                        z:              QGroundControl.zOrderMapItems - 1
                    }
                }

                GeoFenceMapVisuals {
                    map:                    editorMap
                    myGeoFenceController:   _geoFenceController
                    interactive:            _editingLayer == _layerGeoFence
                    homePosition:           _missionController.plannedHomePosition
                    planView:               true
                    opacity:                _editingLayer != _layerGeoFence ? editorMap._nonInteractiveOpacity : 1
                }

                RallyPointMapVisuals {
                    map:                    editorMap
                    myRallyPointController: _rallyPointController
                    interactive:            _editingLayer == _layerRallyPoints
                    planView:               true
                    opacity:                _editingLayer != _layerRallyPoints ? editorMap._nonInteractiveOpacity : 1
                }

                UTMSPMapVisuals {
                    id: utmspvisual
                    enabled:                _utmspEnabled
                    map:                    editorMap
                    currentMissionItems:    _visualItems
                    myGeoFenceController:   _geoFenceController
                    interactive:            _editingLayer == _layerUTMSP
                    homePosition:           _missionController.plannedHomePosition
                    planView:               true
                    opacity:                _editingLayer != _layerUTMSP ? editorMap._nonInteractiveOpacity : 1
                    resetCheck:             _resetGeofencePolygon
                }

                Connections {
                    target: utmspEditor
                    function onResetGeofencePolygonTriggered() {
                        resetTimer.start()
                    }
                }
                Timer {
                    id: resetTimer
                    interval: 2500
                    running: false
                    repeat: false
                    onTriggered: {
                        _resetGeofencePolygon = true
                    }
                }
            }
        } // mapCard

        //-----------------------------------------------------------
        // Left tool strip (toggled by the top-left hamburger button)
        ToolStrip {
            id:                 toolStrip
            visible:            _menuOpen
            anchors.left:       panel.left
            anchors.top:        panel.top
            anchors.leftMargin: Math.round(16 * _u)
            anchors.topMargin:  exitPlanButton.y + exitPlanButton.height + Math.round(16 * _u)
            z:                  QGroundControl.zOrderWidgets + 5
            radius:             14   // rounded menu container
            maxHeight:          parent.height - toolStrip.y

            readonly property int fileButtonIndex:      0
            readonly property int takeoffButtonIndex:   1
            readonly property int waypointButtonIndex:  2
            readonly property int roiButtonIndex:       3
            readonly property int patternButtonIndex:   4
            readonly property int landButtonIndex:      5
            readonly property int centerButtonIndex:    6

            property bool _isRallyLayer:    _editingLayer == _layerRallyPoints
            property bool _isMissionLayer:  _editingLayer == _layerMission
            property bool _isUtmspLayer:     _editingLayer == _layerUTMSP

            ToolStripActionList {
                id: toolStripActionList
                model: [
                    ToolStripAction {
                        text:                   qsTr("File")
                        enabled:                !_planMasterController.syncInProgress
                        visible:                true
                        showAlternateIcon:      _planMasterController.dirty
                        iconSource:             "/qmlimages/MapSync.svg"
                        alternateIconSource:    "/qmlimages/MapSyncChanged.svg"
                        dropPanelComponent:     syncDropPanel
                    },
                    ToolStripAction {
                        text:       qsTr("Takeoff")
                        iconSource: "/res/takeoff.svg"
                        enabled:    _missionController.isInsertTakeoffValid
                        visible:    (toolStrip._isMissionLayer || toolStrip._isUtmspLayer) && !_planMasterController.controllerVehicle.rover
                        onTriggered: {
                            toolStrip.allAddClickBoolsOff()
                            insertTakeoffItemAfterCurrent()
                            _triggerSubmit = true
                            rightPanel.visible = true
                        }
                    },
                    ToolStripAction {
                        id:                 addWaypointRallyPointAction
                        text:               _editingLayer == _layerRallyPoints ? qsTr("Rally Point") : qsTr("Waypoint")
                        iconSource:         "/qmlimages/MapAddMission.svg"
                        enabled:            toolStrip._isRallyLayer ? true : _missionController.flyThroughCommandsAllowed
                        visible:            toolStrip._isRallyLayer || toolStrip._isMissionLayer || toolStrip._isUtmspLayer
                        checkable:          true
                        onCheckedChanged:   { if (checked) rightPanel.visible = true }
                    },
                    ToolStripAction {
                        text:               _missionController.isROIActive ? qsTr("Cancel ROI") : qsTr("ROI")
                        iconSource:         "/qmlimages/MapAddMission.svg"
                        enabled:            !_missionController.onlyInsertTakeoffValid
                        visible:            toolStrip._isMissionLayer && _planMasterController.controllerVehicle.roiModeSupported
                        checkable:          !_missionController.isROIActive
                        onCheckedChanged:   _addROIOnClick = checked
                        onTriggered: {
                            if (_missionController.isROIActive) {
                                toolStrip.allAddClickBoolsOff()
                                insertCancelROIAfterCurrent()
                            }
                            rightPanel.visible = true
                        }
                        property bool myAddROIOnClick: _addROIOnClick
                        onMyAddROIOnClickChanged: checked = _addROIOnClick
                    },
                    ToolStripAction {
                        text:               _singleComplexItem ? _missionController.complexMissionItemNames[0] : qsTr("Pattern")
                        iconSource:         "/qmlimages/MapDrawShape.svg"
                        enabled:            _missionController.flyThroughCommandsAllowed
                        visible:            toolStrip._isMissionLayer
                        dropPanelComponent: _singleComplexItem ? undefined : patternDropPanel
                        onTriggered: {
                            toolStrip.allAddClickBoolsOff()
                            if (_singleComplexItem) {
                                insertComplexItemAfterCurrent(_missionController.complexMissionItemNames[0])
                            }
                            rightPanel.visible = true
                        }
                    },
                    ToolStripAction {
                        text:       _planMasterController.controllerVehicle.multiRotor
                                    ? qsTr("Return")
                                    : _missionController.isInsertLandValid && _missionController.hasLandItem
                                      ? qsTr("Alt Land")
                                      : qsTr("Land")
                        iconSource: "/res/rtl.svg"
                        enabled:    _missionController.isInsertLandValid
                        visible:    toolStrip._isMissionLayer || toolStrip._isUtmspLayer
                        onTriggered: {
                            toolStrip.allAddClickBoolsOff()
                            insertLandItemAfterCurrent()
                            rightPanel.visible = true
                        }
                    },
                    ToolStripAction {
                        text:               qsTr("Center")
                        iconSource:         "/qmlimages/MapCenter.svg"
                        enabled:            true
                        visible:            true
                        dropPanelComponent: centerMapDropPanel
                        onTriggered: {
                            rightPanel.visible = true
                        }
                    }
                ]
            }

            model: toolStripActionList.model

            function allAddClickBoolsOff() {
                _addROIOnClick =        false
                addWaypointRallyPointAction.checked = false
            }

            onDropped: allAddClickBoolsOff()
        }

        //-----------------------------------------------------------
        // Right pane for mission editing controls
        Rectangle {
            id:                 rightPanel
            // height follows the cards, capped at 70% of the window height (no empty space below)
            readonly property real _gap:            Math.round(ScreenTools.defaultFontPixelHeight * 0.25)
            readonly property real _panelMargins:   20
            readonly property real _neededHeight: {
                if (_editingLayer === _layerGeoFence) {
                    return rightControls.height + _gap + geoFenceEditor.contentHeight
                } else if (_editingLayer === _layerRallyPoints) {
                    return rightControls.height + _gap
                            + (rallyPointHeader.visible ? rallyPointHeader.height + _gap : 0)
                            + (rallyPointEditor.visible ? rallyPointEditor.height : 0)
                } else if (_editingLayer === _layerUTMSP) {
                    return ScreenTools.defaultFontPixelHeight * 24 - _panelMargins
                }
                return rightControls.height + _gap * 2 + missionItemEditorListView.contentHeight
            }
            height:             Math.min(Math.round(panel.height * 0.70), Math.max(Math.round(ScreenTools.defaultFontPixelHeight * 6), _panelMargins + _neededHeight))
            visible:            false   // hidden by default; appears when a menu option is clicked
            width:{
                 if(_utmspEnabled){
                     _rightPanelWidth + ScreenTools.defaultFontPixelWidth * 21.667
                 }
                 else{
                     _rightPanelWidth
                 }
             }
            color:              _cCard
            radius:             14
            border.width:       1
            border.color:       _cBorder
            opacity:            visible ? 1.0 : 0.0
            clip:               true
            Behavior on opacity { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
            anchors.top:        panel.top
            anchors.topMargin:  Math.round(ScreenTools.defaultFontPixelWidth * 1.5)
            anchors.right:      parent.right
            anchors.rightMargin: Math.round(ScreenTools.defaultFontPixelWidth * 1.5)
        }
        //-------------------------------------------------------
        // Right Panel Controls
        Item {
            anchors.fill:           rightPanel
            anchors.margins:        10
            clip:                   true   // inset content so the rounded panel corners show (card style)
            visible:                rightPanel.visible   // only show controls when the panel is open
            opacity:                rightPanel.visible ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
            DeadMouseArea {
                anchors.fill:   parent
            }
            Column {
                id:                 rightControls
                spacing:            ScreenTools.defaultFontPixelHeight * 0.5
                anchors.left:       parent.left
                anchors.right:      parent.right
                anchors.top:        parent.top
                //-------------------------------------------------------
                // Mission Controls (Expanded)
                QGCTabBar {
                    id:         layerTabBar
                    width:      parent.width
                    visible:    QGroundControl.corePlugin.options.enablePlanViewSelector  && !_utmspEnabled
                    Component.onCompleted: currentIndex = 0
                    QGCTabButton {
                        text:       qsTr("Mission")
                    }
                    QGCTabButton {
                        text:       qsTr("Fence")
                        enabled:    _geoFenceController.supported
                    }
                    QGCTabButton {
                        text:       qsTr("Rally")
                        enabled:    _rallyPointController.supported
                    }
                }

                QGCTabBar {
                    id:         layerTabBarUTMSP
                    width:      parent.width
                    visible:    QGroundControl.corePlugin.options.enablePlanViewSelector && _utmspEnabled
                    QGCTabButton {
                        text:       qsTr("Mission")
                    }
                    QGCTabButton {
                        text:       qsTr("Rally")
                        enabled:    _rallyPointController.supported
                    }
                    QGCTabButton {
                        id: utmspbutton
                        text:       qsTr("UTM-Adapter")
                        visible: _utmspEnabled
                    }
                }
            }
            //-------------------------------------------------------
            // Mission Item Editor
            Item {
                id:                     missionItemEditor
                anchors.left:           parent.left
                anchors.right:          parent.right
                anchors.top:            rightControls.bottom
                anchors.topMargin:      ScreenTools.defaultFontPixelHeight * 0.25
                anchors.bottom:         parent.bottom
                anchors.bottomMargin:   ScreenTools.defaultFontPixelHeight * 0.25
                visible:                _editingLayer == _layerMission && !planControlColapsed
                QGCListView {
                    id:                 missionItemEditorListView
                    anchors.fill:       parent
                    spacing:            ScreenTools.defaultFontPixelHeight / 4
                    orientation:        ListView.Vertical
                    model:              _missionController.visualItems
                    cacheBuffer:        Math.max(height * 2, 0)
                    clip:               true
                    currentIndex:       _missionController.currentPlanViewSeqNum
                    highlightMoveDuration: 250
                    visible:            _editingLayer == _layerMission && !planControlColapsed
                    //-- List Elements
                    delegate: MissionItemEditor {
                        map:            editorMap
                        masterController:  _planMasterController
                        missionItem:    object
                        width:          missionItemEditorListView.width
                        readOnly:       false
                        onClicked: (sequenceNumber) => { _missionController.setCurrentPlanViewSeqNum(object.sequenceNumber, false) }
                        onRemove: {
                            var removeVIIndex = index
                            _missionController.removeVisualItem(removeVIIndex)
                            if (removeVIIndex >= _missionController.visualItems.count) {
                                removeVIIndex--
                            }
                        }
                        onSelectNextNotReadyItem:   selectNextNotReady()
                    }
                }
            }
            // GeoFence Editor
            GeoFenceEditor {
                id:                     geoFenceEditor
                anchors.top:            rightControls.bottom
                anchors.topMargin:      ScreenTools.defaultFontPixelHeight * 0.25
                anchors.bottom:         parent.bottom
                anchors.left:           parent.left
                anchors.right:          parent.right
                myGeoFenceController:   _geoFenceController
                flightMap:              editorMap
                visible:                _editingLayer == _layerGeoFence
            }

            // Rally Point Editor
            RallyPointEditorHeader {
                id:                     rallyPointHeader
                anchors.top:            rightControls.bottom
                anchors.topMargin:      ScreenTools.defaultFontPixelHeight * 0.25
                anchors.left:           parent.left
                anchors.right:          parent.right
                visible:                _editingLayer == _layerRallyPoints
                controller:             _rallyPointController
            }
            RallyPointItemEditor {
                id:                     rallyPointEditor
                anchors.top:            rallyPointHeader.bottom
                anchors.topMargin:      ScreenTools.defaultFontPixelHeight * 0.25
                anchors.left:           parent.left
                anchors.right:          parent.right
                visible:                _editingLayer == _layerRallyPoints && _rallyPointController.points.count
                rallyPoint:             _rallyPointController.currentRallyPoint
                controller:             _rallyPointController
            }
            UTMSPAdapterEditor{
                id: utmspEditor
                enabled:                 _utmspEnabled
                anchors.top:             rightControls.bottom
                anchors.topMargin:       ScreenTools.defaultFontPixelHeight * 0.25
                anchors.bottom:          parent.bottom
                anchors.left:            parent.left
                anchors.right:           parent.right
                currentMissionItems:     _visualItems
                myGeoFenceController:    _geoFenceController
                flightMap:               editorMap
                visible:                 _editingLayer == _layerUTMSP
                triggerSubmitButton:     _triggerSubmit
                resetRegisterFlightPlan: _resetRegisterFlightPlan
            }
        }

        QGCLabel {
            // Elevation provider notice on top of terrain plot
            readonly property string _licenseString: QGroundControl.elevationProviderNotice

            id:                         licenseLabel
            visible:                    terrainStatus.visible && _licenseString !== ""
            anchors.bottom:             terrainStatus.top
            anchors.horizontalCenter:   terrainStatus.horizontalCenter
            anchors.bottomMargin:       ScreenTools.defaultFontPixelWidth * 0.5
            font.pointSize:             ScreenTools.smallFontPointSize
            text:                       qsTr("Powered by %1").arg(_licenseString)
        }

        // Footer graph (bottom-left), stats card at footer right
        TerrainStatus {
            id:                 terrainStatus
            anchors.margins:    _toolsMargin
            anchors.leftMargin: Math.round(16 * _u)
            anchors.bottomMargin: Math.round(16 * _u)
            anchors.left:       parent.left
            anchors.bottom:     parent.bottom
            width:              Math.max(200, footerTopContent.x - Math.round(16 * _u) - Math.round(10 * _u))
            height:             footerTopContent.height
            radius:             12
            missionController:  _missionController
            visible:            _internalVisible && _editingLayer === _layerMission && QGroundControl.corePlugin.options.showMissionStatus

            onSetCurrentSeqNum: _missionController.setCurrentPlanViewSeqNum(seqNum, true)

            property bool _internalVisible: _planViewSettings.showMissionItemStatus.rawValue

            function toggleVisible() {
                _internalVisible = !_internalVisible
                _planViewSettings.showMissionItemStatus.rawValue = _internalVisible
            }
        }

        // Footer stats card: Total Mission (3 tiles) + Selected Waypoint (5 tiles)
        Rectangle {
            id:                 footerTopContent
            anchors.right:      parent.right
            anchors.bottom:     parent.bottom
            anchors.rightMargin:  Math.round(16 * _u)
            anchors.bottomMargin: Math.round(16 * _u)
            width:              Math.min(parent.width * 0.46, Math.round(640 * _u))
            height:             footerColumn.height + (footerTopContent._padV * 2)   // follows content, matches elevation card height
            radius:             12
            color:              _cCard
            border.width:       1
            border.color:       _cBorder
            visible:            _editingLayer === _layerMission && terrainStatus.visible
            clip:               true

            readonly property real   _padH:     Math.round(12 * _u)
            readonly property real   _padV:     Math.round(12 * _u)
            readonly property real   _gap:      Math.round(8 * _u)
            readonly property real   _tilePadTop: Math.round(6 * _u)
            readonly property real   _labelPx:  Math.max(9,  Math.round(10 * _u))
            readonly property real   _valPx:    Math.max(12, Math.round(14 * _u))
            readonly property real   _titlePx:  Math.max(11, Math.round(12 * _u))
            readonly property real   _labelH:   Math.max(12, Math.round(_labelPx * 1.4))
            readonly property real   _valH:     Math.max(16, Math.round(_valPx * 1.4))
            readonly property real   _titleH:   Math.max(15, Math.round(_titlePx * 1.45))
            readonly property real   _tilePadBottom: Math.round(5 * _u)
            // tile height follows the text it holds so values never spill past the tile/card
            readonly property real   _tileH:    _tilePadTop + _labelH + 1 + _valH + _tilePadBottom
            readonly property real   _innerW:   Math.max(0, width - 2 * _padH)
            readonly property real   _tileW3:   Math.max(40, (_innerW - 2 * _gap) / 3)
            readonly property real   _tileW5:   Math.max(28, (_innerW - 4 * _gap) / 5)
            readonly property var    _item:     _missionController ? _missionController.currentPlanViewItem : null
            readonly property bool   _valid:    _item !== null && _item !== undefined
            readonly property string _hUnit:    QGroundControl.unitsConversion.appSettingsHorizontalDistanceUnitsString
            readonly property string _vUnit:    QGroundControl.unitsConversion.appSettingsVerticalDistanceUnitsString

            function _h(v) {
                return isNaN(v) ? "-.-" : QGroundControl.unitsConversion.metersToAppSettingsHorizontalDistanceUnits(v).toFixed(1) + " " + _hUnit
            }
            function _v(v) {
                return isNaN(v) ? "-.-" : QGroundControl.unitsConversion.metersToAppSettingsVerticalDistanceUnits(v).toFixed(1) + " " + _vUnit
            }
            function _grad() {
                var it = _item
                if (!_valid || !it || !(it.distance > 0)) return "-.-"
                var g = Math.atan(it.altDifference / it.distance) * (180.0 / Math.PI)
                return isNaN(g) ? "-.-" : g.toFixed(0) + qsTr(" deg")
            }

            Column {
                id:                 footerColumn
                anchors.left:       parent.left
                anchors.right:      parent.right
                anchors.top:        parent.top
                anchors.leftMargin: footerTopContent._padH
                anchors.rightMargin: footerTopContent._padH
                anchors.topMargin:  footerTopContent._padV
                spacing:            footerTopContent._gap

                QGCLabel {
                    text:           qsTr("Total Mission")
                    height:         footerTopContent._titleH
                    verticalAlignment: Text.AlignVCenter
                    color:          _cText
                    font.pixelSize: footerTopContent._titlePx
                    font.weight:    Font.DemiBold
                }

                // ---- Total Mission: DISTANCE | MAX TELEM DIST | TIME ----
                Row {
                    spacing: footerTopContent._gap
                    height:  footerTopContent._tileH

                    Rectangle {
                        width:  footerTopContent._tileW3
                        height: parent.height
                        radius: 8
                        color:  _cPanel
                        Column {
                            anchors.left:       parent.left
                            anchors.leftMargin: Math.round(10 * _u)
                            anchors.top:        parent.top
                            anchors.topMargin:  footerTopContent._tilePadTop
                            spacing:            1
                            QGCLabel { text: qsTr("DISTANCE"); color: _cMuted; font.pixelSize: footerTopContent._labelPx; font.weight: Font.DemiBold; font.letterSpacing: 0.5; height: footerTopContent._labelH }
                            QGCLabel { text: footerTopContent._h(_missionController.missionPlannedDistance); color: _cText; font.pixelSize: footerTopContent._valPx; font.weight: Font.Bold; height: footerTopContent._valH }
                        }
                    }
                    Rectangle {
                        width:  footerTopContent._tileW3
                        height: parent.height
                        radius: 8
                        color:  _cPanel
                        Column {
                            anchors.left:       parent.left
                            anchors.leftMargin: Math.round(10 * _u)
                            anchors.top:        parent.top
                            anchors.topMargin:  footerTopContent._tilePadTop
                            spacing:            1
                            QGCLabel { text: qsTr("MAX TELEM DIST"); color: _cMuted; font.pixelSize: footerTopContent._labelPx; font.weight: Font.DemiBold; font.letterSpacing: 0.5; height: footerTopContent._labelH }
                            QGCLabel { text: footerTopContent._h(_missionController.missionMaxTelemetry); color: _cText; font.pixelSize: footerTopContent._valPx; font.weight: Font.Bold; height: footerTopContent._valH }
                        }
                    }
                    Rectangle {
                        width:  footerTopContent._tileW3
                        height: parent.height
                        radius: 8
                        color:  _cPanel
                        Column {
                            anchors.left:       parent.left
                            anchors.leftMargin: Math.round(10 * _u)
                            anchors.top:        parent.top
                            anchors.topMargin:  footerTopContent._tilePadTop
                            spacing:            1
                            QGCLabel { text: qsTr("TIME"); color: _cMuted; font.pixelSize: footerTopContent._labelPx; font.weight: Font.DemiBold; font.letterSpacing: 0.5; height: footerTopContent._labelH }
                            QGCLabel {
                                text:           _missionController.missionTime ? Qt.formatTime(new Date(2021, 0, 0, 0, 0, Number(_missionController.missionTime)), 'hh:mm:ss') : "00:00:00"
                                height:         footerTopContent._valH
                                color:          _cText
                                font.pixelSize: footerTopContent._valPx
                                font.weight:    Font.Bold
                            }
                        }
                    }
                }

                QGCLabel {
                    text:           qsTr("Selected Waypoint")
                    height:         footerTopContent._titleH
                    verticalAlignment: Text.AlignVCenter
                    color:          _cText
                    font.pixelSize: footerTopContent._titlePx
                    font.weight:    Font.DemiBold
                }

                // ---- Selected Waypoint: ALT DIFF | AZIMUTH | DIST PREV | GRADIENT | HEADING ----
                Row {
                    spacing: footerTopContent._gap
                    height:  footerTopContent._tileH

                    Rectangle {
                        width:  footerTopContent._tileW5
                        height: parent.height
                        radius: 8
                        color:  _cPanel
                        Column {
                            anchors.left:       parent.left
                            anchors.leftMargin: Math.round(8 * _u)
                            anchors.top:        parent.top
                            anchors.topMargin:  footerTopContent._tilePadTop
                            spacing:            1
                            QGCLabel { text: qsTr("ALT DIFF"); color: _cMuted; font.pixelSize: footerTopContent._labelPx; font.weight: Font.DemiBold; font.letterSpacing: 0.5; height: footerTopContent._labelH }
                            QGCLabel { text: footerTopContent._valid ? footerTopContent._v(footerTopContent._item.altDifference) : "-.-"; color: _cText; font.pixelSize: footerTopContent._valPx; font.weight: Font.Bold; height: footerTopContent._valH }
                        }
                    }
                    Rectangle {
                        width:  footerTopContent._tileW5
                        height: parent.height
                        radius: 8
                        color:  _cPanel
                        Column {
                            anchors.left:       parent.left
                            anchors.leftMargin: Math.round(8 * _u)
                            anchors.top:        parent.top
                            anchors.topMargin:  footerTopContent._tilePadTop
                            spacing:            1
                            QGCLabel { text: qsTr("AZIMUTH"); color: _cMuted; font.pixelSize: footerTopContent._labelPx; font.weight: Font.DemiBold; font.letterSpacing: 0.5; height: footerTopContent._labelH }
                            QGCLabel { text: footerTopContent._valid && !isNaN(footerTopContent._item.azimuth) ? (Math.round(footerTopContent._item.azimuth) % 360) : "-.-"; color: _cText; font.pixelSize: footerTopContent._valPx; font.weight: Font.Bold; height: footerTopContent._valH }
                        }
                    }
                    Rectangle {
                        width:  footerTopContent._tileW5
                        height: parent.height
                        radius: 8
                        color:  _cPanel
                        Column {
                            anchors.left:       parent.left
                            anchors.leftMargin: Math.round(8 * _u)
                            anchors.top:        parent.top
                            anchors.topMargin:  footerTopContent._tilePadTop
                            spacing:            1
                            QGCLabel { text: qsTr("DIST PREV"); color: _cMuted; font.pixelSize: footerTopContent._labelPx; font.weight: Font.DemiBold; font.letterSpacing: 0.5; height: footerTopContent._labelH }
                            QGCLabel { text: footerTopContent._valid ? footerTopContent._h(footerTopContent._item.distance) : "-.-"; color: _cText; font.pixelSize: footerTopContent._valPx; font.weight: Font.Bold; height: footerTopContent._valH }
                        }
                    }
                    Rectangle {
                        width:  footerTopContent._tileW5
                        height: parent.height
                        radius: 8
                        color:  _cPanel
                        Column {
                            anchors.left:       parent.left
                            anchors.leftMargin: Math.round(8 * _u)
                            anchors.top:        parent.top
                            anchors.topMargin:  footerTopContent._tilePadTop
                            spacing:            1
                            QGCLabel { text: qsTr("GRADIENT"); color: _cMuted; font.pixelSize: footerTopContent._labelPx; font.weight: Font.DemiBold; font.letterSpacing: 0.5; height: footerTopContent._labelH }
                            QGCLabel { text: footerTopContent._grad(); color: _cMuted; font.pixelSize: footerTopContent._valPx; font.weight: Font.Bold; height: footerTopContent._valH }
                        }
                    }
                    Rectangle {
                        width:  footerTopContent._tileW5
                        height: parent.height
                        radius: 8
                        color:  _cPanel
                        Column {
                            anchors.left:       parent.left
                            anchors.leftMargin: Math.round(8 * _u)
                            anchors.top:        parent.top
                            anchors.topMargin:  footerTopContent._tilePadTop
                            spacing:            1
                            QGCLabel { text: qsTr("HEADING"); color: _cMuted; font.pixelSize: footerTopContent._labelPx; font.weight: Font.DemiBold; font.letterSpacing: 0.5; height: footerTopContent._labelH }
                            QGCLabel { text: footerTopContent._valid && !isNaN(footerTopContent._item.missionVehicleYaw) ? (Math.round(footerTopContent._item.missionVehicleYaw) % 360) : "-.-"; color: _cMuted; font.pixelSize: footerTopContent._valPx; font.weight: Font.Bold; height: footerTopContent._valH }
                        }
                    }
                }
            }
        }
        MapScale {
            id:                     mapScale
            anchors.margins:        _toolsMargin
            anchors.bottom:         terrainStatus.visible ? terrainStatus.top : parent.bottom
            anchors.left:           toolStrip.y + toolStrip.height + _toolsMargin > mapScale.y ? toolStrip.right: parent.left
            mapControl:             editorMap
            buttonsOnLeft:          true
            planStyle:              true
            terrainButtonVisible:   _editingLayer === _layerMission
            terrainButtonChecked:   terrainStatus.visible
            onTerrainButtonClicked: terrainStatus.toggleVisible()
        }
    }

    function showLoadFromFileOverwritePrompt(title) {
        mainWindow.showMessageDialog(title,
                                     qsTr("You have unsaved/unsent changes. Loading from a file will lose these changes. Are you sure you want to load from a file?"),
                                     Dialog.Yes | Dialog.Cancel,
                                     function() { _planMasterController.loadFromSelectedFile() } )
    }

    Component {
        id: createPlanRemoveAllPromptDialog

        QGCSimpleMessageDialog {
            title:      qsTr("Create Plan")
            text:       qsTr("Are you sure you want to remove current plan and create a new plan? ")
            buttons:    Dialog.Yes | Dialog.No

            property var mapCenter
            property var planCreator

            onAccepted: planCreator.createPlan(mapCenter)
        }
    }

    function clearButtonClicked() {
        mainWindow.showMessageDialog(qsTr("Clear"),
                                     qsTr("Are you sure you want to remove all mission items and clear the mission from the vehicle?"),
                                     Dialog.Yes | Dialog.Cancel,
                                     function() { _planMasterController.removeAllFromVehicle();
                                                  _missionController.setCurrentPlanViewSeqNum(0, true);
                                                  if(_utmspEnabled)
                                                    {_resetRegisterFlightPlan = true;
                                                      QGroundControl.utmspManager.utmspVehicle.triggerActivationStatusBar(false);
                                                      UTMSPStateStorage.startTimeStamp = "";
                                                      UTMSPStateStorage.showActivationTab = false;
                                                      UTMSPStateStorage.flightID = "";
                                                      UTMSPStateStorage.enableMissionUploadButton = false;
                                                      UTMSPStateStorage.indicatorPendingStatus = true;
                                                      UTMSPStateStorage.indicatorApprovedStatus = false;
                                                      UTMSPStateStorage.indicatorActivatedStatus = false;
                                                      UTMSPStateStorage.currentStateIndex = 0}})
    }

    //- ToolStrip ToolStripDropPanel Components

    Component {
        id: centerMapDropPanel

        CenterMapDropPanel {
            map:            editorMap
            fitFunctions:   mapFitFunctions
        }
    }

    Component {
        id: patternDropPanel

        ColumnLayout {
            spacing:    ScreenTools.defaultFontPixelWidth * 0.5

            QGCLabel {
                text:                qsTr("Create complex pattern:")
                font.bold:           true
                Layout.bottomMargin: Math.round(ScreenTools.defaultFontPixelHeight * 0.2)
            }

            Repeater {
                model: _missionController.complexMissionItemNames

                QGCButton {
                    settingsStyleOverride: true
                    showBorder:           false
                    text:                   modelData
                    Layout.fillWidth:       true

                    onClicked: {
                        insertComplexItemAfterCurrent(modelData)
                        dropPanel.hide()
                    }
                }
            }
        } // Column
    }

    function downloadClicked(title) {
        if (_planMasterController.dirty) {
            mainWindow.showMessageDialog(title,
                                         qsTr("You have unsaved/unsent changes. Loading from the Vehicle will lose these changes. Are you sure you want to load from the Vehicle?"),
                                         Dialog.Yes | Dialog.Cancel,
                                         function() { _planMasterController.loadFromVehicle() })
        } else {
            _planMasterController.loadFromVehicle()
        }
    }

    Component {
        id: syncDropPanel

        ColumnLayout {
            id:         columnHolder
            width:      Math.round(328 * _u)
            spacing:    Math.round(4 * _u)

            property string _overwriteText: qsTr("Plan overwrite")

            // small rounded amber notice at the top of the panel
            Rectangle {
                Layout.fillWidth:   true
                visible:            _planMasterController.dirty
                height:             unsavedChangedLabel.implicitHeight + Math.round(16 * _u)
                radius:             Math.round(8 * _u)
                color:              _light ? "#EAEBEE" : "#2B2E33"
                border.width:       1
                border.color:       _light ? "#CDD0D6" : "#4D525A"

                QGCLabel {
                    id:                 unsavedChangedLabel
                    anchors.left:       parent.left
                    anchors.right:      parent.right
                    anchors.top:        parent.top
                    anchors.leftMargin: Math.round(10 * _u)
                    anchors.rightMargin: Math.round(10 * _u)
                    anchors.topMargin:  Math.round(8 * _u)
                    wrapMode:           Text.WordWrap
                    font.pixelSize:     Math.max(11, Math.round(12 * _u))
                    color:              _light ? "#3D434B" : "#C9CED6"
                    text:               globals.activeVehicle ?
                                            qsTr("You have unsaved changes. You should upload to your vehicle, or save to a file.") :
                                            qsTr("You have unsaved changes.")
                }
            }

            SectionHeader {
                id:                 createSection
                Layout.fillWidth:   true
                spacerFactor:       0.35
                text:               qsTr("New Plan")
            }

            GridLayout {
                columns:            4
                columnSpacing:      Math.round(8 * _u)
                rowSpacing:         Math.round(6 * _u)
                Layout.fillWidth:   true
                visible:            createSection.checked

                Repeater {
                    model: _planMasterController.planCreators

                    Item {
                        id:     button
                        Layout.fillWidth:     true
                        Layout.preferredWidth: 1
                        implicitHeight: planCreatorThumb.height + Math.round(5 * _u) + Math.ceil(planCreatorNameLabel.font.pixelSize * 2.8)

                        property bool highlighted: mouseArea.containsMouse
                        property bool pressed:     mouseArea.pressed

                        Rectangle {
                            id:             planCreatorThumb
                            anchors.left:   parent.left
                            anchors.right:  parent.right
                            height:         Math.max(36, Math.round(56 * _u))
                            radius:         8
                            clip:           true
                            color:          _cPanel

                            Image {
                                id:                 planCreatorImage
                                anchors.fill:       parent
                                source:             object.imageResource
                                sourceSize.width:   width
                                sourceSize.height:  height
                                fillMode:           Image.PreserveAspectCrop
                                mipmap:             true
                            }
                        }

                        QGCLabel {
                            id:                     planCreatorNameLabel
                            anchors.top:            planCreatorThumb.bottom
                            anchors.topMargin:      Math.round(5 * _u)
                            anchors.left:           parent.left
                            anchors.right:          parent.right
                            horizontalAlignment:    Text.AlignHCenter
                            text:                   object.name
                            color:                  _cText
                            font.pixelSize:         Math.max(11, Math.round(12 * _u))
                            wrapMode:               Text.WordWrap
                            maximumLineCount:       2
                            elide:                  Text.ElideRight
                        }

                        QGCMouseArea {
                            id:                 mouseArea
                            anchors.fill:       parent
                            hoverEnabled:       true
                            preventStealing:    true
                            onClicked:          {
                                if (_planMasterController.containsItems) {
                                    createPlanRemoveAllPromptDialog.createObject(mainWindow, { mapCenter: _mapCenter(), planCreator: object }).open()
                                } else {
                                    object.createPlan(_mapCenter())
                                }
                                dropPanel.hide()
                            }

                            function _mapCenter() {
                                var centerPoint = Qt.point(editorMap.centerViewport.left + (editorMap.centerViewport.width / 2), editorMap.centerViewport.top + (editorMap.centerViewport.height / 2))
                                return editorMap.toCoordinate(centerPoint, false /* clipToViewPort */)
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth:       true
                Layout.preferredHeight: 1
                Layout.topMargin:       Math.round(4 * _u)
                Layout.bottomMargin:    0
                color:                  _cLine
                visible:                createSection.checked && storageSection.checked
            }

            SectionHeader {
                id:                 storageSection
                Layout.fillWidth:   true
                spacerFactor:       0.35
                text:               qsTr("File")
            }

            ColumnLayout {
                visible:            storageSection.checked
                spacing:            0
                Layout.fillWidth:   true

                PanelRowButton {
                    Layout.fillWidth:   true
                    text:               qsTr("Open...")
                    iconSource:         "qrc:/InstrumentValueIcons/folder-outline.svg"
                    enabled:            !_planMasterController.syncInProgress
                    onClicked: {
                        dropPanel.hide()
                        if (_planMasterController.dirty) {
                            showLoadFromFileOverwritePrompt(columnHolder._overwriteText)
                        } else {
                            _planMasterController.loadFromSelectedFile()
                        }
                    }
                }

                PanelRowButton {
                    Layout.fillWidth:   true
                    text:               qsTr("Save")
                    iconSource:         "qrc:/InstrumentValueIcons/save-disk.svg"
                    enabled:            !_planMasterController.syncInProgress && _planMasterController.currentPlanFile !== ""
                    onClicked: {
                        dropPanel.hide()
                        if(_planMasterController.currentPlanFile !== "") {
                            _planMasterController.saveToCurrent()
                        } else {
                            _planMasterController.saveToSelectedFile()
                        }
                    }
                }

                PanelRowButton {
                    Layout.fillWidth:   true
                    text:               qsTr("Save As...")
                    iconSource:         "qrc:/InstrumentValueIcons/folder-outline-add.svg"
                    enabled:            !_planMasterController.syncInProgress && _planMasterController.containsItems
                    onClicked: {
                        dropPanel.hide()
                        _planMasterController.saveToSelectedFile()
                    }
                }

                PanelRowButton {
                    Layout.fillWidth:   true
                    text:               qsTr("Export as KML...")
                    iconSource:         "qrc:/InstrumentValueIcons/edit-copy.svg"
                    enabled:            !_planMasterController.syncInProgress && _visualItems.count > 1
                    onClicked: {
                        // First point does not count
                        if (_visualItems.count < 2) {
                            mainWindow.showMessageDialog(qsTr("KML"), qsTr("You need at least one item to create a KML."))
                            return
                        }
                        dropPanel.hide()
                        _planMasterController.saveKmlToSelectedFile()
                    }
                }
            }

            Rectangle {
                Layout.fillWidth:       true
                Layout.preferredHeight: 1
                Layout.topMargin:       Math.round(4 * _u)
                Layout.bottomMargin:    0
                color:                  _cLine
                visible:                storageSection.checked && vehicleSection.checked
            }

            SectionHeader {
                id:                 vehicleSection
                Layout.fillWidth:   true
                spacerFactor:       0.35
                text:               qsTr("Vehicle")
            }

            ColumnLayout {
                visible:            vehicleSection.checked
                spacing:            0
                Layout.fillWidth:   true

                PanelRowButton {
                    Layout.fillWidth:   true
                    text:               qsTr("Upload")
                    iconSource:         "qrc:/InstrumentValueIcons/cloud-upload.svg"
                    enabled:            !_planMasterController.offline && !_planMasterController.syncInProgress && _planMasterController.containsItems
                    visible:            !QGroundControl.corePlugin.options.disableVehicleConnection
                    onClicked: {
                        dropPanel.hide()
                        _planMasterController.upload()
                    }
                }

                PanelRowButton {
                    Layout.fillWidth:   true
                    text:               qsTr("Download")
                    iconSource:         "qrc:/InstrumentValueIcons/inbox-download.svg"
                    enabled:            !_planMasterController.offline && !_planMasterController.syncInProgress
                    visible:            !QGroundControl.corePlugin.options.disableVehicleConnection
                    onClicked: {
                        dropPanel.hide()
                        downloadClicked(columnHolder._overwriteText)
                    }
                }

                PanelRowButton {
                    Layout.fillWidth:   true
                    text:               qsTr("Clear")
                    iconSource:         "qrc:/InstrumentValueIcons/trash.svg"
                    destructive:        true
                    enabled:            !_planMasterController.offline && !_planMasterController.syncInProgress
                    visible:            !QGroundControl.corePlugin.options.disableVehicleConnection
                    onClicked: {
                        dropPanel.hide()
                        clearButtonClicked()
                    }
                }
            }
        }
    }

    Connections {
        target: utmspEditor
        function onVehicleIDSent(id) {
            _vehicleID = id
        }
    }
    Connections {
        target: utmspEditor
        function onRemoveFlightPlanTriggered() {
            _planMasterController.removeAllFromVehicle();
            _missionController.setCurrentPlanViewSeqNum(0, true);
            if(_utmspEnabled){_resetRegisterFlightPlan = true}
        }
    }
}
