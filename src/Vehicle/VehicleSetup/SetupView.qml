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
import QGroundControl.AutoPilotPlugin
import QGroundControl.Palette
import QGroundControl.Controls
import QGroundControl.ScreenTools
import QGroundControl.MultiVehicleManager

Rectangle {
    id:     setupView
    color:  _cBackdrop
    z:      QGroundControl.zOrderTopMost

    // This need to block click event leakage to underlying map.
    DeadMouseArea {
        anchors.fill: parent
    }

    QGCPalette { id: qgcPal; colorGroupEnabled: true }

    readonly property real      _defaultTextHeight: ScreenTools.defaultFontPixelHeight
    readonly property real      _defaultTextWidth:  ScreenTools.defaultFontPixelWidth
    readonly property real      _horizontalMargin:  _defaultTextWidth / 2
    readonly property real      _verticalMargin:    _defaultTextHeight / 2
    readonly property real      _buttonWidth:       _defaultTextWidth * 18
    readonly property string    _armedVehicleText:  qsTr("This operation cannot be performed while the vehicle is armed.")

    // Theme tokens (mirror AppSettings.qml:29-39)
    readonly property bool  _light:         qgcPal.globalTheme === QGCPalette.Light
    readonly property color _cContent:      _light ? "#FFFFFF" : "#202020"
    readonly property color _cBackdrop:     _light ? "#D9DADF" : "#000000"
    readonly property color _cSidebar:      _light ? "#ECEDF0" : "#404040"
    readonly property color _cLine:         _light ? "#CDCED4" : "#404040"
    readonly property color _cItemText:     _light ? "#1F2328" : "#E6EAF0"
    readonly property color _cItemHover:    _light ? "#E0E1E5" : "#222D3A"
    readonly property color _cItemSelected: _light ? "#D1D2D8" : "#2E3B4B"
    readonly property real  _frameMargin:   16
    readonly property real  _frameRadius:   18
    readonly property real  _sidebarW:      ScreenTools.defaultFontPixelWidth * 35
    readonly property real  _buttonHeight:  ScreenTools.isTinyScreen ? ScreenTools.defaultFontPixelHeight * 3 : ScreenTools.defaultFontPixelHeight * 2

    // Rounded page frame
    Rectangle {
        id:                 frame
        anchors.fill:       parent
        anchors.margins:    _frameMargin
        radius:             _frameRadius
        color:              _cContent
        border.color:       _cLine
        border.width:       1
    }
    // Sidebar background: rounded on the outer corners, square on the inner edge
    Rectangle {
        id:                 sidebarBg
        anchors.left:       frame.left
        anchors.top:        frame.top
        anchors.bottom:     frame.bottom
        anchors.margins:    1
        width:              _sidebarW
        radius:             _frameRadius - 1
        color:              _cSidebar
    }
    Rectangle {
        anchors.right:      sidebarBg.right
        anchors.top:        sidebarBg.top
        anchors.bottom:     sidebarBg.bottom
        width:              _frameRadius
        color:              _cSidebar
    }
    Rectangle {
        id:                 sidebarLine
        anchors.left:       sidebarBg.right
        anchors.top:        sidebarBg.top
        anchors.bottom:     sidebarBg.bottom
        width:              1
        color:              _cLine
    }
    // Back row inside the sidebar
    Item {
        id:                 backRow
        anchors.top:        frame.top
        anchors.topMargin:  _frameMargin
        anchors.left:       frame.left
        anchors.leftMargin: 12
        width:              _sidebarW - 24
        height:             _buttonHeight
        Rectangle {
            anchors.fill:   parent
            radius:         10
            color:          backMouse.containsMouse ? setupView._cItemHover : "transparent"
        }
        RowLayout {
            anchors.fill:       parent
            anchors.leftMargin: ScreenTools.defaultFontPixelWidth * 0.75
            spacing:            ScreenTools.defaultFontPixelWidth
            Item {
                Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 0.6
                Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 0.9
                Layout.alignment:       Qt.AlignVCenter
                Canvas {
                    property color arrowColor: setupView._cItemText
                    onArrowColorChanged: requestPaint()
                    anchors.fill: parent
                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.reset()
                        ctx.lineWidth   = 2
                        ctx.lineCap     = "round"
                        ctx.lineJoin    = "round"
                        ctx.strokeStyle = arrowColor
                        ctx.beginPath()
                        ctx.moveTo(width - 2, 2)
                        ctx.lineTo(2, height / 2)
                        ctx.lineTo(width - 2, height - 2)
                        ctx.stroke()
                    }
                }
            }
            QGCLabel {
                Layout.fillWidth:   true
                Layout.alignment:   Qt.AlignVCenter
                verticalAlignment:  Text.AlignVCenter
                text:               qsTr("Exit Vehicle Configuration")
            }
        }
        MouseArea {
            id:                 backMouse
            anchors.fill:       parent
            hoverEnabled:       true
            cursorShape:        Qt.PointingHandCursor
            onClicked: {
                if (mainWindow.allowViewSwitch()) {
                    mainWindow.exitTool()
                }
            }
        }
    }

    property bool   _vehicleArmed:                  QGroundControl.multiVehicleManager.activeVehicle ? QGroundControl.multiVehicleManager.activeVehicle.armed : false
    property string _messagePanelText:              qsTr("missing message panel text")
    property bool   _fullParameterVehicleAvailable: QGroundControl.multiVehicleManager.parameterReadyVehicleAvailable && !QGroundControl.multiVehicleManager.activeVehicle.parameterManager.missingParameters
    property var    _corePlugin:                    QGroundControl.corePlugin

    function showSummaryPanel() {
        if (mainWindow.allowViewSwitch()) {
            _showSummaryPanel()
        }
    }

    function _showSummaryPanel() {
        if (_fullParameterVehicleAvailable) {
            if (QGroundControl.multiVehicleManager.activeVehicle.autopilotPlugin.vehicleComponents.length === 0) {
                panelLoader.setSourceComponent(noComponentsVehicleSummaryComponent)
            } else {
                panelLoader.setSource("qrc:/qml/QGroundControl/VehicleSetup/VehicleSummary.qml")
            }
        } else if (QGroundControl.multiVehicleManager.parameterReadyVehicleAvailable) {
            panelLoader.setSourceComponent(missingParametersVehicleSummaryComponent)
        } else {
            panelLoader.setSourceComponent(disconnectedVehicleSummaryComponent)
        }
        summaryButton.checked = true
    }

    function showPanel(button, qmlSource) {
        if (mainWindow.allowViewSwitch()) {
            button.checked = true
            panelLoader.setSource(qmlSource)
        }
    }

    function showVehicleComponentPanel(vehicleComponent)
    {
        if (mainWindow.allowViewSwitch()) {
            var autopilotPlugin = QGroundControl.multiVehicleManager.activeVehicle.autopilotPlugin
            var prereq = autopilotPlugin.prerequisiteSetup(vehicleComponent)
            if (prereq !== "") {
                _messagePanelText = qsTr("%1 setup must be completed prior to %2 setup.").arg(prereq).arg(vehicleComponent.name)
                panelLoader.setSourceComponent(messagePanelComponent)
            } else {
                panelLoader.setSource(vehicleComponent.setupSource, vehicleComponent)
                for(var i = 0; i < componentRepeater.count; i++) {
                    var obj = componentRepeater.itemAt(i);
                    if (obj.text === vehicleComponent.name) {
                        obj.checked = true
                        break;
                    }
                }
            }
        }
    }

    function showParametersPanel() {
        if (mainWindow.allowViewSwitch()) {
            parametersButton.checked = true
            panelLoader.setSource("qrc:/qml/QGroundControl/VehicleSetup/SetupParameterEditor.qml")
        }
    }

    Component.onCompleted: _showSummaryPanel()

    Connections {
        target: QGroundControl.corePlugin
        onShowAdvancedUIChanged: {
            if(!QGroundControl.corePlugin.showAdvancedUI) {
                _showSummaryPanel()
            }
        }
    }

    Connections {
        target: QGroundControl.multiVehicleManager
        onParameterReadyVehicleAvailableChanged: {
            if (QGroundControl.multiVehicleManager.parameterReadyVehicleAvailable || summaryButton.checked || !firmwareButton.checked) {
                // Show/Reload the Summary panel when:
                //      A new vehicle shows up
                //      The summary panel is already showing and the active vehicle goes away
                //      The active vehicle goes away and we are not on the Firmware panel.
                summaryButton.checked = true
                _showSummaryPanel()
            }
        }
    }

    Component {
        id: noComponentsVehicleSummaryComponent
        Rectangle {
            color: setupView._cContent
            QGCLabel {
                anchors.margins:        _defaultTextWidth * 2
                anchors.fill:           parent
                verticalAlignment:      Text.AlignVCenter
                horizontalAlignment:    Text.AlignHCenter
                wrapMode:               Text.WordWrap
                font.pointSize:         ScreenTools.mediumFontPointSize
                text:                   qsTr("%1 does not currently support setup of your vehicle type. ").arg(QGroundControl.appName) +
                                        "If your vehicle is already configured you can still Fly."
                onLinkActivated: (link) => Qt.openUrlExternally(link)
            }
        }
    }

    Component {
        id: disconnectedVehicleSummaryComponent
        Rectangle {
            color: setupView._cContent
            QGCLabel {
                anchors.margins:        _defaultTextWidth * 2
                anchors.fill:           parent
                verticalAlignment:      Text.AlignVCenter
                horizontalAlignment:    Text.AlignHCenter
                wrapMode:               Text.WordWrap
                font.pointSize:         ScreenTools.largeFontPointSize
                text:                   qsTr("Vehicle settings and info will display after connecting your vehicle.") +
                                        (ScreenTools.isMobile || !_corePlugin.options.showFirmwareUpgrade ? "" : " Click Firmware on the left to upgrade your vehicle.")

                onLinkActivated: (link) => Qt.openUrlExternally(link)
            }
        }
    }

    Component {
        id: missingParametersVehicleSummaryComponent

        Rectangle {
            color: setupView._cContent

            QGCLabel {
                anchors.margins:        _defaultTextWidth * 2
                anchors.fill:           parent
                verticalAlignment:      Text.AlignVCenter
                horizontalAlignment:    Text.AlignHCenter
                wrapMode:               Text.WordWrap
                font.pointSize:         ScreenTools.mediumFontPointSize
                text:                   qsTr("You are currently connected to a vehicle but it did not return the full parameter list. ") +
                                        qsTr("As a result, the full set of vehicle setup options are not available.")

                onLinkActivated: (link) => Qt.openUrlExternally(link)
            }
        }
    }

    Component {
        id: messagePanelComponent

        Item {
            QGCLabel {
                anchors.margins:        _defaultTextWidth * 2
                anchors.fill:           parent
                verticalAlignment:      Text.AlignVCenter
                horizontalAlignment:    Text.AlignHCenter
                wrapMode:               Text.WordWrap
                font.pointSize:         ScreenTools.mediumFontPointSize
                text:                   _messagePanelText
            }
        }
    }

    QGCFlickable {
        id:                 buttonScroll
        width:              _sidebarW - 24
        anchors.topMargin:  _verticalMargin
        anchors.top:        backRow.bottom
        anchors.bottom:     frame.bottom
        anchors.bottomMargin: _frameMargin
        anchors.leftMargin: 12
        anchors.left:       frame.left
        contentHeight:      buttonColumn.height
        flickableDirection: Flickable.VerticalFlick
        clip:               true
        boundsBehavior:     Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {
            id:             vScrollBar
            parent:         buttonScroll.parent
            anchors.top:    buttonScroll.top
            anchors.bottom: buttonScroll.bottom
            anchors.right:  sidebarLine.left
            anchors.rightMargin: 1
            width:          4
            policy:         ScrollBar.AsNeeded
            visible:        buttonScroll.contentHeight > buttonScroll.height
            contentItem: Rectangle {
                implicitWidth:  4
                radius:         2
                color:          setupView._light ? "#C0C4CC" : "#4B5563"
                opacity:        vScrollBar.active || vScrollBar.hovered ? 0.8 : 0.2
                Behavior on opacity { NumberAnimation { duration: 150 } }
            }
        }

        ColumnLayout {
            id:         buttonColumn
            width:      buttonScroll.width
            spacing:    4

            ConfigButton {
                id:                 summaryButton
                icon.source:        "/qmlimages/VehicleSummaryIcon.png"
                checked:            true
                text:               qsTr("Summary")
                Layout.fillWidth:   true
                textColor:              setupView._cItemText
                padding:                ScreenTools.defaultFontPixelWidth * 0.75
                Layout.minimumHeight:   ScreenTools.defaultFontPixelHeight * 2
                Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 2
                background: Rectangle {
                    radius: 10
                    color:  summaryButton.checked || summaryButton.pressed ? setupView._cItemSelected
                            : summaryButton.hovered ? setupView._cItemHover
                            : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Rectangle {
                        anchors.left:           parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width:                  (summaryButton.hovered || summaryButton.checked || summaryButton.pressed) ? 3 : 0
                        height:                 parent.height * 0.55
                        radius:                 2
                        color:                  summaryButton.textColor
                        visible:                width > 0
                        Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    }
                }
                contentItem: RowLayout {
                    spacing: ScreenTools.defaultFontPixelWidth
                    Rectangle {
                        Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 1.35
                        Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 1.35
                        Layout.alignment:       Qt.AlignVCenter
                        radius:                 7
                        color:                  "#6B7280"
                        scale:                  summaryButton.hovered ? 1.1 : 1.0
                        Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        QGCColoredImage {
                            anchors.centerIn:   parent
                            source:             summaryButton.icon.source
                            color:              "#FFFFFF"
                            width:              parent.width * 0.62
                            height:             parent.height * 0.62
                            fillMode:           Image.PreserveAspectFit
                        }
                    }
                    QGCLabel {
                        Layout.fillWidth:    true
                        Layout.alignment:    Qt.AlignVCenter
                        text:                summaryButton.text
                        color:               summaryButton.textColor
                        font.pointSize:      ScreenTools.defaultFontPointSize * 0.95
                        horizontalAlignment: QGCLabel.AlignLeft
                    }
                }

                onClicked: showSummaryPanel()
            }

            ConfigButton {
                id:                 flowButton
                visible:            QGroundControl.multiVehicleManager.activeVehicle ? QGroundControl.multiVehicleManager.activeVehicle.flowImageIndex > 0 : false
                text:               qsTr("Optical Flow")
                Layout.fillWidth:   true
                textColor:              setupView._cItemText
                padding:                ScreenTools.defaultFontPixelWidth * 0.75
                Layout.minimumHeight:   ScreenTools.defaultFontPixelHeight * 2
                Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 2
                background: Rectangle {
                    radius: 10
                    color:  flowButton.checked || flowButton.pressed ? setupView._cItemSelected
                            : flowButton.hovered ? setupView._cItemHover
                            : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Rectangle {
                        anchors.left:           parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width:                  (flowButton.hovered || flowButton.checked || flowButton.pressed) ? 3 : 0
                        height:                 parent.height * 0.55
                        radius:                 2
                        color:                  flowButton.textColor
                        visible:                width > 0
                        Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    }
                }
                contentItem: RowLayout {
                    spacing: ScreenTools.defaultFontPixelWidth
                    Rectangle {
                        Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 1.35
                        Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 1.35
                        Layout.alignment:       Qt.AlignVCenter
                        radius:                 7
                        color:                  "#6B7280"
                        scale:                  flowButton.hovered ? 1.1 : 1.0
                        Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        QGCColoredImage {
                            anchors.centerIn:   parent
                            source:             flowButton.icon.source
                            color:              "#FFFFFF"
                            width:              parent.width * 0.62
                            height:             parent.height * 0.62
                            fillMode:           Image.PreserveAspectFit
                        }
                    }
                    QGCLabel {
                        Layout.fillWidth:    true
                        Layout.alignment:    Qt.AlignVCenter
                        text:                flowButton.text
                        color:               flowButton.textColor
                        font.pointSize:      ScreenTools.defaultFontPointSize * 0.95
                        horizontalAlignment: QGCLabel.AlignLeft
                    }
                }
                onClicked:          showPanel(this, "qrc:/qml/QGroundControl/VehicleSetup/OpticalFlowSensor.qml")
            }

            ConfigButton {
                id:                 joystickButton
                icon.source:      "/qmlimages/Joystick.png"
                setupComplete:      _activeJoystick ? _activeJoystick.calibrated || _buttonsOnly : false
                visible:            _fullParameterVehicleAvailable && joystickManager.joysticks.length !== 0
                text:               _forcedToButtonsOnly ? qsTr("Buttons") : qsTr("Joystick")
                Layout.fillWidth:   true
                textColor:              setupView._cItemText
                padding:                ScreenTools.defaultFontPixelWidth * 0.75
                Layout.minimumHeight:   ScreenTools.defaultFontPixelHeight * 2
                Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 2
                background: Rectangle {
                    radius: 10
                    color:  joystickButton.checked || joystickButton.pressed ? setupView._cItemSelected
                            : joystickButton.hovered ? setupView._cItemHover
                            : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Rectangle {
                        anchors.left:           parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width:                  (joystickButton.hovered || joystickButton.checked || joystickButton.pressed) ? 3 : 0
                        height:                 parent.height * 0.55
                        radius:                 2
                        color:                  joystickButton.textColor
                        visible:                width > 0
                        Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    }
                }
                contentItem: RowLayout {
                    spacing: ScreenTools.defaultFontPixelWidth
                    Rectangle {
                        Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 1.35
                        Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 1.35
                        Layout.alignment:       Qt.AlignVCenter
                        radius:                 7
                        color:                  "#6B7280"
                        scale:                  joystickButton.hovered ? 1.1 : 1.0
                        Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        QGCColoredImage {
                            anchors.centerIn:   parent
                            source:             joystickButton.icon.source
                            color:              "#FFFFFF"
                            width:              parent.width * 0.62
                            height:             parent.height * 0.62
                            fillMode:           Image.PreserveAspectFit
                        }
                    }
                    QGCLabel {
                        Layout.fillWidth:    true
                        Layout.alignment:    Qt.AlignVCenter
                        text:                joystickButton.text
                        color:               joystickButton.textColor
                        font.pointSize:      ScreenTools.defaultFontPointSize * 0.95
                        horizontalAlignment: QGCLabel.AlignLeft
                    }
                }
                onClicked:          showPanel(this, "qrc:/qml/QGroundControl/VehicleSetup/JoystickConfig.qml")

                property var    _activeJoystick:        joystickManager.activeJoystick
                property bool   _buttonsOnly:           _activeJoystick ? _activeJoystick.axisCount == 0 : false
                property bool   _forcedToButtonsOnly:   !QGroundControl.corePlugin.options.allowJoystickSelection && _buttonsOnly
            }

            Repeater {
                id:     componentRepeater
                model:  _fullParameterVehicleAvailable ? QGroundControl.multiVehicleManager.activeVehicle.autopilotPlugin.vehicleComponents : 0

                ConfigButton {
                    id:                 componentButton
                    icon.source:      modelData.iconResource
                    setupComplete:      modelData.setupComplete
                    text:               modelData.name
                    visible:            modelData.setupSource.toString() !== ""
                    Layout.fillWidth:   true
                    textColor:              setupView._cItemText
                    padding:                ScreenTools.defaultFontPixelWidth * 0.75
                    Layout.minimumHeight:   ScreenTools.defaultFontPixelHeight * 2
                    Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 2
                    background: Rectangle {
                        radius: 10
                        color:  componentButton.checked || componentButton.pressed ? setupView._cItemSelected
                                : componentButton.hovered ? setupView._cItemHover
                                : "transparent"
                        Behavior on color { ColorAnimation { duration: 120 } }
                        Rectangle {
                            anchors.left:           parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            width:                  (componentButton.hovered || componentButton.checked || componentButton.pressed) ? 3 : 0
                            height:                 parent.height * 0.55
                            radius:                 2
                            color:                  componentButton.textColor
                            visible:                width > 0
                            Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                        }
                    }
                    contentItem: RowLayout {
                        spacing: ScreenTools.defaultFontPixelWidth
                        Rectangle {
                            Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 1.35
                            Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 1.35
                            Layout.alignment:       Qt.AlignVCenter
                            radius:                 7
                            color:                  "#6B7280"
                            scale:                  componentButton.hovered ? 1.1 : 1.0
                            Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                            QGCColoredImage {
                                anchors.centerIn:   parent
                                source:             componentButton.icon.source
                                color:              "#FFFFFF"
                                width:              parent.width * 0.62
                                height:             parent.height * 0.62
                                fillMode:           Image.PreserveAspectFit
                            }
                        }
                        QGCLabel {
                            Layout.fillWidth:    true
                            Layout.alignment:    Qt.AlignVCenter
                            text:                componentButton.text
                            color:               componentButton.textColor
                            font.pointSize:      ScreenTools.defaultFontPointSize * 0.95
                            horizontalAlignment: QGCLabel.AlignLeft
                        }
                    }
                    onClicked:          showVehicleComponentPanel(componentUrl)

                    property var componentUrl: modelData
                }
            }

            ConfigButton {
                id:                 parametersButton
                visible:            QGroundControl.multiVehicleManager.parameterReadyVehicleAvailable &&
                                    !QGroundControl.multiVehicleManager.activeVehicle.usingHighLatencyLink &&
                                    _corePlugin.showAdvancedUI
                text:               qsTr("Parameters")
                Layout.fillWidth:   true
                icon.source:        "/qmlimages/subMenuButtonImage.png"
                textColor:              setupView._cItemText
                padding:                ScreenTools.defaultFontPixelWidth * 0.75
                Layout.minimumHeight:   ScreenTools.defaultFontPixelHeight * 2
                Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 2
                background: Rectangle {
                    radius: 10
                    color:  parametersButton.checked || parametersButton.pressed ? setupView._cItemSelected
                            : parametersButton.hovered ? setupView._cItemHover
                            : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Rectangle {
                        anchors.left:           parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width:                  (parametersButton.hovered || parametersButton.checked || parametersButton.pressed) ? 3 : 0
                        height:                 parent.height * 0.55
                        radius:                 2
                        color:                  parametersButton.textColor
                        visible:                width > 0
                        Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    }
                }
                contentItem: RowLayout {
                    spacing: ScreenTools.defaultFontPixelWidth
                    Rectangle {
                        Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 1.35
                        Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 1.35
                        Layout.alignment:       Qt.AlignVCenter
                        radius:                 7
                        color:                  "#6B7280"
                        scale:                  parametersButton.hovered ? 1.1 : 1.0
                        Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        QGCColoredImage {
                            anchors.centerIn:   parent
                            source:             parametersButton.icon.source
                            color:              "#FFFFFF"
                            width:              parent.width * 0.62
                            height:             parent.height * 0.62
                            fillMode:           Image.PreserveAspectFit
                        }
                    }
                    QGCLabel {
                        Layout.fillWidth:    true
                        Layout.alignment:    Qt.AlignVCenter
                        text:                parametersButton.text
                        color:               parametersButton.textColor
                        font.pointSize:      ScreenTools.defaultFontPointSize * 0.95
                        horizontalAlignment: QGCLabel.AlignLeft
                    }
                }
                onClicked:          showPanel(this, "qrc:/qml/QGroundControl/VehicleSetup/SetupParameterEditor.qml")
            }

            ConfigButton {
                id:                 firmwareButton
                icon.source:      "/qmlimages/FirmwareUpgradeIcon.png"
                visible:            !ScreenTools.isMobile && _corePlugin.options.showFirmwareUpgrade
                text:               qsTr("Firmware")
                Layout.fillWidth:   true
                textColor:              setupView._cItemText
                padding:                ScreenTools.defaultFontPixelWidth * 0.75
                Layout.minimumHeight:   ScreenTools.defaultFontPixelHeight * 2
                Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 2
                background: Rectangle {
                    radius: 10
                    color:  firmwareButton.checked || firmwareButton.pressed ? setupView._cItemSelected
                            : firmwareButton.hovered ? setupView._cItemHover
                            : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Rectangle {
                        anchors.left:           parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width:                  (firmwareButton.hovered || firmwareButton.checked || firmwareButton.pressed) ? 3 : 0
                        height:                 parent.height * 0.55
                        radius:                 2
                        color:                  firmwareButton.textColor
                        visible:                width > 0
                        Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    }
                }
                contentItem: RowLayout {
                    spacing: ScreenTools.defaultFontPixelWidth
                    Rectangle {
                        Layout.preferredWidth:  ScreenTools.defaultFontPixelHeight * 1.35
                        Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 1.35
                        Layout.alignment:       Qt.AlignVCenter
                        radius:                 7
                        color:                  "#6B7280"
                        scale:                  firmwareButton.hovered ? 1.1 : 1.0
                        Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        QGCColoredImage {
                            anchors.centerIn:   parent
                            source:             firmwareButton.icon.source
                            color:              "#FFFFFF"
                            width:              parent.width * 0.62
                            height:             parent.height * 0.62
                            fillMode:           Image.PreserveAspectFit
                        }
                    }
                    QGCLabel {
                        Layout.fillWidth:    true
                        Layout.alignment:    Qt.AlignVCenter
                        text:                firmwareButton.text
                        color:               firmwareButton.textColor
                        font.pointSize:      ScreenTools.defaultFontPointSize * 0.95
                        horizontalAlignment: QGCLabel.AlignLeft
                    }
                }

                onClicked: showPanel(this, "qrc:/qml/QGroundControl/VehicleSetup/FirmwareUpgrade.qml")
            }
        }
    }

    Rectangle {
        id:                     divider
        visible:                false   // visual only: sidebarLine replaces this divider
        anchors.topMargin:      _verticalMargin
        anchors.bottomMargin:   _verticalMargin
        anchors.leftMargin:     _horizontalMargin
        anchors.left:           buttonScroll.right
        anchors.top:            parent.top
        anchors.bottom:         parent.bottom
        width:                  1
        color:                  qgcPal.windowShade
    }

    Loader {
        id:                     panelLoader
        anchors.margins:        6
        anchors.left:           sidebarLine.right
        anchors.right:          frame.right
        anchors.top:            frame.top
        anchors.bottom:         frame.bottom

        function setSource(source, vehicleComponent) {
            panelLoader.source = ""
            panelLoader.vehicleComponent = vehicleComponent
            panelLoader.source = source
        }

        function setSourceComponent(sourceComponent, vehicleComponent) {
            panelLoader.sourceComponent = undefined
            panelLoader.vehicleComponent = vehicleComponent
            panelLoader.sourceComponent = sourceComponent
        }

        property var vehicleComponent
    }
}
