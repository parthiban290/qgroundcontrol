import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.ScreenTools
import QGroundControl.Controls
import QGroundControl.FactControls
import QGroundControl.Palette

// Camera section for mission item editors
Column {
    anchors.left:   parent.left
    anchors.right:  parent.right
    spacing:        _margin

    property alias buttonGroup:  cameraSectionHeader.buttonGroup
    property alias showSpacer:      cameraSectionHeader.showSpacer
    property alias checked:         cameraSectionHeader.checked

    property var    _camera:        missionItem.cameraSection
    property real   _fieldWidth:    ScreenTools.defaultFontPixelWidth * 9
    property real   _margin:        ScreenTools.defaultFontPixelWidth / 2
    property int    _compactFontPx: Math.max(11, Math.round(ScreenTools.defaultFontPixelHeight * 0.72))

    SectionHeader {
        id:             cameraSectionHeader
        anchors.left:   parent.left
        anchors.right:  parent.right
        text:           qsTr("Camera")
        checked:        false
    }

    Column {
        anchors.left:   parent.left
        anchors.right:  parent.right
        spacing:        _margin
        visible:        cameraSectionHeader.checked

        FactComboBox {
            id:             cameraActionCombo
            anchors.left:   parent.left
            anchors.right:  parent.right
            fact:           _camera.cameraAction
            indexModel:     false
            font.pixelSize: _compactFontPx
        }

        RowLayout {
            anchors.left:   parent.left
            anchors.right:  parent.right
            spacing:        ScreenTools.defaultFontPixelWidth
            visible:        _camera.cameraAction.rawValue === 1

            QGCLabel {
                text:               qsTr("Time")
                font.pixelSize:     _compactFontPx
                Layout.fillWidth:   true
            }
            FactTextField {
                fact:                   _camera.cameraPhotoIntervalTime
                font.pixelSize:         _compactFontPx
                Layout.preferredWidth:  _fieldWidth
                Layout.minimumWidth:    ScreenTools.defaultFontPixelWidth * 5
            }
        }

        RowLayout {
            anchors.left:   parent.left
            anchors.right:  parent.right
            spacing:        ScreenTools.defaultFontPixelWidth
            visible:        _camera.cameraAction.rawValue === 2

            QGCLabel {
                text:               qsTr("Distance")
                font.pixelSize:     _compactFontPx
                Layout.fillWidth:   true
            }
            FactTextField {
                fact:                   _camera.cameraPhotoIntervalDistance
                font.pixelSize:         _compactFontPx
                Layout.preferredWidth:  _fieldWidth
                Layout.minimumWidth:    ScreenTools.defaultFontPixelWidth * 5
            }
        }

        RowLayout {
            anchors.left:   parent.left
            anchors.right:  parent.right
            spacing:        ScreenTools.defaultFontPixelWidth
            visible:        _camera.cameraModeSupported

            QGCCheckBox {
                id:                 modeCheckBox
                text:               qsTr("Mode")
                textFontPointSize:  ScreenTools.smallFontPointSize
                checked:            _camera.specifyCameraMode
                onClicked:          _camera.specifyCameraMode = checked
            }
            FactComboBox {
                fact:               _camera.cameraMode
                indexModel:         false
                font.pixelSize:     _compactFontPx
                enabled:            modeCheckBox.checked
                Layout.fillWidth:   true
            }
        }

        GridLayout {
            anchors.left:   parent.left
            anchors.right:  parent.right
            columnSpacing:  ScreenTools.defaultFontPixelWidth / 2
            rowSpacing:     0
            columns:        3

            QGCLabel { text: qsTr("Gimbal"); font.pixelSize: _compactFontPx }
            QGCLabel { text: qsTr("Pitch"); font.pixelSize: _compactFontPx }
            QGCLabel { text: qsTr("Yaw"); font.pixelSize: _compactFontPx }

            QGCCheckBox {
                id:                 gimbalCheckBox
                checked:            _camera.specifyGimbal
                onClicked:          _camera.specifyGimbal = checked
                Layout.fillWidth:   true
            }
            FactTextField {
                fact:           _camera.gimbalPitch
                font.pixelSize: _compactFontPx
                implicitWidth:  ScreenTools.defaultFontPixelWidth * 7.5
                enabled:        gimbalCheckBox.checked
            }

            FactTextField {
                fact:           _camera.gimbalYaw
                font.pixelSize: _compactFontPx
                implicitWidth:  ScreenTools.defaultFontPixelWidth * 7.5
                enabled:        gimbalCheckBox.checked
            }
        }
    }
}
