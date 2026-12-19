import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core

pragma ComponentBehavior: Bound

FloatingWindow {
    id: root

    required property var settingsModel
    required property var networkModel
    required property var bluetoothModel
    required property var controlsModel
    required property var powerModel
    required property var powerMenuModel
    required property var defaultsModel
    required property var autostartModel
    required property var agentModel
    required property var appearanceModel
    required property var accessibilityModel
    required property var notificationModel
    required property var panelSettingsModel
    required property var systemManagementModel
    property var desktopUpdateModel: null
    required property var clock

    title: "dwm settings"
    visible: settingsModel.visible
    screen: settingsModel.targetScreen
    implicitWidth: Theme.scaledSize(920)
    implicitHeight: Theme.scaledSize(640)
    color: Theme.transparent

    readonly property bool compactRail: root.width < Theme.scaledSize(640)

    function sectionIcon(sectionId) {
        if (sectionId === "displays") return "󰍹";
        if (sectionId === "input") return "󰌌";
        if (sectionId === "network") return "󰤨";
        if (sectionId === "bluetooth") return "󰂯";
        if (sectionId === "audio") return "󰕾";
        if (sectionId === "power") return "󰐥";
        if (sectionId === "defaults") return "󰀻";
        if (sectionId === "agent") return "󰚩";
        if (sectionId === "appearance") return "󰏘";
        if (sectionId === "system") return "󰒓";
        return "󰒓";
    }

    function statusColor(status) {
        if (status === "available") return Theme.success;
        if (status === "partial" || status === "restricted") return Theme.warning;
        if (status === "unavailable") return Theme.danger;
        return Theme.menuMutedText;
    }

    function focusSearch() {
        settingsSearch.forceActiveFocus();
        settingsSearch.cursorPosition = settingsSearch.text.length;
    }

    onVisibleChanged: {
        if (visible) {
            Qt.callLater(root.focusSearch);
        } else if (root.settingsModel.visible) {
            root.settingsModel.close();
        }
    }

    ShellSurface {
        anchors.fill: parent
        radius: 0
        margin: 0

        Item {
            anchors.fill: parent
            focus: true

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) {
                    root.settingsModel.close();
                    event.accepted = true;
                }
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                Rectangle {
                    id: topBar

                    Layout.fillWidth: true
                    Layout.preferredHeight: Theme.scaledSize(40)
                    color: Theme.barBackground

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacingXl
                        anchors.rightMargin: Theme.spacingXl
                        spacing: Theme.spacingLg

                        UiText {
                            text: "Settings"
                            color: Theme.textStrong
                            font.pixelSize: Theme.fontSubtitleSize
                            font.bold: true
                        }

                        Rectangle {
                            Layout.preferredWidth: Theme.scaledSize(7)
                            Layout.preferredHeight: Theme.scaledSize(7)
                            radius: width / 2
                            color: root.settingsModel.busy ? Theme.accent
                                : root.settingsModel.discoveryState === "failure" ? Theme.danger
                                : Theme.success
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.maximumWidth: Theme.scaledSize(340)
                            Layout.preferredHeight: Theme.scaledSize(28)
                            color: settingsSearch.activeFocus ? Theme.controlFocusFill : Theme.menuBackground
                            border.color: settingsSearch.activeFocus ? Theme.controlFocusBorder : Theme.controlNormalBorder
                            border.width: settingsSearch.activeFocus ? Theme.controlFocusBorderWidth : Theme.controlBorderWidth
                            radius: Theme.controlRadius

                            UiText {
                                anchors.left: parent.left
                                anchors.leftMargin: Theme.spacingLg
                                anchors.verticalCenter: parent.verticalCenter
                                text: "/"
                                color: settingsSearch.activeFocus ? Theme.menuActionText : Theme.menuMutedText
                                font.pixelSize: Theme.fontBodySmallSize
                                font.bold: true
                            }

                            TextInput {
                                id: settingsSearch

                                anchors.fill: parent
                                anchors.leftMargin: Theme.scaledSize(24)
                                anchors.rightMargin: Theme.spacingLg
                                verticalAlignment: TextInput.AlignVCenter
                                color: Theme.controlFocusText
                                selectionColor: Theme.accent
                                selectedTextColor: Theme.accentText
                                text: root.settingsModel.searchQuery
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontBodySize
                                clip: true

                                onTextChanged: root.settingsModel.setSearch(text)

                                Keys.onPressed: event => {
                                    if (event.key === Qt.Key_Down) {
                                        root.settingsModel.selectRelative(1);
                                        event.accepted = true;
                                    } else if (event.key === Qt.Key_Up) {
                                        root.settingsModel.selectRelative(-1);
                                        event.accepted = true;
                                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                        if (root.settingsModel.filteredSections.length > 0) {
                                            root.settingsModel.selectSection(root.settingsModel.filteredSections[root.settingsModel.selectedIndex].id);
                                        }
                                        event.accepted = true;
                                    } else if (event.key === Qt.Key_Escape) {
                                        root.settingsModel.close();
                                        event.accepted = true;
                                    }
                                }
                            }

                            UiText {
                                anchors.left: parent.left
                                anchors.leftMargin: Theme.scaledSize(24)
                                anchors.verticalCenter: parent.verticalCenter
                                visible: settingsSearch.text.length === 0
                                text: "Filter sections..."
                                color: Theme.menuMutedText
                                font.pixelSize: Theme.fontBodySmallSize
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        ShellButton {
                            label: root.settingsModel.busy ? "..." : "Refresh"
                            enabled: !root.settingsModel.busy
                            onActivated: root.settingsModel.refresh()
                        }

                        ShellButton {
                            label: "Close"
                            onActivated: root.settingsModel.close()
                        }
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 1
                        color: Theme.controlNormalBorder
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 0

                    Rectangle {
                        id: sectionRail

                        Layout.preferredWidth: root.compactRail ? Theme.scaledSize(44) : Theme.scaledSize(156)
                        Layout.fillHeight: true
                        color: Theme.menuBackground

                        ListView {
                            id: sectionList

                            anchors.fill: parent
                            anchors.margins: Theme.spacingMd
                            clip: true
                            spacing: Theme.spacingXxs
                            model: root.settingsModel.filteredSections

                            delegate: Rectangle {
                                id: sectionButton

                                required property int index
                                required property var modelData
                                readonly property bool selected: root.settingsModel.selectedSectionId === modelData.id

                                width: sectionList.width
                                height: Theme.scaledSize(30)
                                color: selected ? Theme.menuSelectedBackground
                                    : sectionMouse.containsMouse ? Theme.menuHoverBackground : Theme.transparent
                                radius: Theme.controlRadius

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 3
                                    height: parent.height - Theme.scaledSize(10)
                                    visible: sectionButton.selected
                                    color: Theme.accentSecondary
                                    radius: 2
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: root.compactRail ? Theme.spacingXs : Theme.spacingLg
                                    anchors.rightMargin: root.compactRail ? Theme.spacingXs : Theme.spacingMd
                                    spacing: Theme.spacingMd

                                    IconText {
                                        Layout.alignment: Qt.AlignVCenter
                                        Layout.fillWidth: root.compactRail
                                        Layout.preferredWidth: root.compactRail ? -1 : Theme.scaledSize(16)
                                        text: root.sectionIcon(sectionButton.modelData.id)
                                        color: sectionButton.selected ? Theme.menuSelectedText
                                            : sectionMouse.containsMouse ? Theme.menuHoverText : Theme.menuMutedText
                                        font.pixelSize: Theme.fontSubtitleSize
                                    }

                                    UiText {
                                        Layout.fillWidth: true
                                        visible: !root.compactRail
                                        text: sectionButton.modelData.label
                                        color: sectionButton.selected ? Theme.menuSelectedText
                                            : sectionMouse.containsMouse ? Theme.menuHoverText : Theme.menuText
                                        font.pixelSize: Theme.fontBodySize
                                        font.bold: sectionButton.selected
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    id: sectionMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.settingsModel.selectSection(sectionButton.modelData.id)
                                }
                            }

                            UiText {
                                parent: sectionList
                                anchors.centerIn: parent
                                visible: sectionList.count === 0
                                text: root.compactRail ? "--" : "No matches"
                                color: Theme.menuMutedText
                                font.pixelSize: Theme.fontBodySmallSize
                            }
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 1
                        Layout.fillHeight: true
                        color: Theme.controlNormalBorder
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        ColumnLayout {
                            id: sectionContent

                            anchors.fill: parent
                            anchors.margins: Theme.spacingLg
                            spacing: Theme.spacingMd

                            RowLayout {
                                id: sectionHeader

                                Layout.fillWidth: true
                                spacing: Theme.spacingMd

                                UiText {
                                    text: root.settingsModel.selectedSection().label
                                    color: Theme.textStrong
                                    font.pixelSize: Theme.fontSubtitleSize
                                    font.bold: true
                                    elide: Text.ElideRight
                                }

                                UiText {
                                    Layout.fillWidth: true
                                    visible: !root.compactRail
                                    text: root.settingsModel.selectedSection().description
                                    color: Theme.menuMutedText
                                    font.pixelSize: Theme.fontBodySmallSize
                                    elide: Text.ElideRight
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 1
                                color: Theme.controlNormalBorder
                            }

                            DeferredSettingsPane {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                selected: root.settingsModel.selectedSectionId === "displays"
                                dataLoading: root.settingsModel.displayState === "loading" || root.settingsModel.displayRefreshPending || root.settingsModel.automaticDisplayBusy || root.settingsModel.automaticDisplayRefreshPending || root.settingsModel.displayActionBusy
                                windowVisible: root.visible
                                sourceComponent: DisplaySettingsPane {
                                    settingsModel: root.settingsModel
                                    systemBatteryPresent: root.powerModel.systemBatteryPresent
                                }
                            }

                            DeferredSettingsPane {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                selected: root.settingsModel.selectedSectionId === "input"
                                dataLoading: root.settingsModel.inputState === "loading" || root.settingsModel.inputRefreshPending || root.settingsModel.inputActionBusy
                                windowVisible: root.visible
                                sourceComponent: InputSettingsPane {
                                    settingsModel: root.settingsModel
                                }
                            }

                            DeferredSettingsPane {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                selected: root.settingsModel.selectedSectionId === "network"
                                dataLoading: root.networkModel.initialLoading
                                windowVisible: root.visible
                                sourceComponent: NetworkSettingsPane {
                                    networkModel: root.networkModel
                                }
                            }

                            DeferredSettingsPane {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                selected: root.settingsModel.selectedSectionId === "bluetooth"
                                dataLoading: root.bluetoothModel.initialLoading
                                windowVisible: root.visible
                                sourceComponent: BluetoothSettingsPane {
                                    bluetoothModel: root.bluetoothModel
                                }
                            }

                            DeferredSettingsPane {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                selected: root.settingsModel.selectedSectionId === "audio"
                                dataLoading: root.controlsModel.initialLoading
                                windowVisible: root.visible
                                sourceComponent: AudioSettingsPane {
                                    controlsModel: root.controlsModel
                                }
                            }

                            DeferredSettingsPane {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                selected: root.settingsModel.selectedSectionId === "power"
                                dataLoading: root.powerModel.initialLoading
                                windowVisible: root.visible
                                sourceComponent: PowerSettingsPane {
                                    powerModel: root.powerModel
                                    powerMenuModel: root.powerMenuModel
                                }
                            }

                            DeferredSettingsPane {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                selected: root.settingsModel.selectedSectionId === "defaults"
                                dataLoading: root.defaultsModel.initialLoading || root.autostartModel.initialLoading
                                windowVisible: root.visible
                                sourceComponent: DefaultsSettingsPane {
                                    defaultsModel: root.defaultsModel
                                    autostartModel: root.autostartModel
                                }
                            }

                            DeferredSettingsPane {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                selected: root.settingsModel.selectedSectionId === "agent"
                                dataLoading: root.agentModel.initialLoading
                                windowVisible: root.visible
                                sourceComponent: AgentSettingsPane {
                                    agentModel: root.agentModel
                                }
                            }

                            DeferredSettingsPane {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                selected: root.settingsModel.selectedSectionId === "appearance"
                                dataLoading: root.appearanceModel.initialLoading || root.accessibilityModel.initialLoading
                                    || root.panelSettingsModel.initialLoading || root.notificationModel.initialLoading || root.settingsModel.busy
                                    || root.settingsModel.capabilityRefreshPending
                                windowVisible: root.visible
                                sourceComponent: AppearanceSettingsPane {
                                    windowVisible: root.visible && root.settingsModel.selectedSectionId === "appearance"
                                    appearanceModel: root.appearanceModel
                                    accessibilityModel: root.accessibilityModel
                                    notificationModel: root.notificationModel
                                    panelSettingsModel: root.panelSettingsModel
                                    textScaleCapability: root.settingsModel.capabilityById(
                                        "accessibility-text-scale")
                                    notificationCapability: root.settingsModel.capabilityById(
                                        "accessibility-notifications")
                                    capabilities: root.settingsModel.capabilitiesForSection("appearance")
                                        .filter(function(capability) {
                                            return capability.id !== "themes" && capability.id !== "wallpaper";
                                        })
                                }
                            }

                            DeferredSettingsPane {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                selected: root.settingsModel.selectedSectionId === "system"
                                dataLoading: root.systemManagementModel.initialLoading || (root.desktopUpdateModel && root.desktopUpdateModel.initialLoading)
                                windowVisible: root.visible
                                sourceComponent: SystemSettingsPane {
                                    desktopUpdateModel: root.desktopUpdateModel
                                    clockText: root.clock.settingsText
                                    systemManagementModel: root.systemManagementModel
                                    capabilities: root.settingsModel.capabilitiesForSection("system")
                                }
                            }

                            ListView {
                                id: capabilityList

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                visible: root.settingsModel.selectedSectionId !== "displays"
                                    && root.settingsModel.selectedSectionId !== "input"
                                    && root.settingsModel.selectedSectionId !== "network"
                                    && root.settingsModel.selectedSectionId !== "bluetooth"
                                    && root.settingsModel.selectedSectionId !== "audio"
                                    && root.settingsModel.selectedSectionId !== "power"
                                    && root.settingsModel.selectedSectionId !== "defaults"
                                    && root.settingsModel.selectedSectionId !== "agent"
                                    && root.settingsModel.selectedSectionId !== "appearance"
                                    && root.settingsModel.selectedSectionId !== "system"
                                clip: true
                                spacing: Theme.spacingSm
                                model: root.settingsModel.capabilitiesForSection(root.settingsModel.selectedSectionId)

                                delegate: Rectangle {
                                    id: capabilityCard

                                    required property var modelData
                                    readonly property color stateColor: root.statusColor(modelData.status)

                                    width: capabilityList.width
                                    height: Math.max(68, cardColumn.implicitHeight + 12)
                                    color: Theme.controlNormalFill
                                    border.color: Theme.controlNormalBorder
                                    border.width: Theme.controlBorderWidth
                                    radius: Theme.largeSurfaceCardRadius

                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.top: parent.top
                                        anchors.bottom: parent.bottom
                                        width: 4
                                        color: capabilityCard.stateColor
                                        radius: 2
                                    }

                                    ColumnLayout {
                                        id: cardColumn

                                        anchors.fill: parent
                                        anchors.leftMargin: 12
                                        anchors.rightMargin: 10
                                        anchors.topMargin: 6
                                        anchors.bottomMargin: 6
                                        spacing: Theme.spacingXs

                                        RowLayout {
                                            Layout.fillWidth: true

                                            UiText {
                                                Layout.fillWidth: true
                                                text: capabilityCard.modelData.label
                                                color: Theme.controlNormalText
                                                font.pixelSize: Theme.fontBodySize
                                                font.bold: true
                                                elide: Text.ElideRight
                                            }

                                            Rectangle {
                                                implicitWidth: capabilityStatus.implicitWidth + (Theme.controlPaddingX * 2)
                                                implicitHeight: Theme.pillHeight
                                                color: Theme.transparent
                                                border.color: capabilityCard.stateColor
                                                border.width: Theme.controlBorderWidth
                                                radius: Theme.pillRadius

                                                UiText {
                                                    id: capabilityStatus
                                                    anchors.centerIn: parent
                                                    text: capabilityCard.modelData.status.toUpperCase()
                                                    color: capabilityCard.stateColor
                                                    font.pixelSize: Theme.fontCaptionSize
                                                    font.bold: true
                                                }
                                            }
                                        }

                                        UiText {
                                            Layout.fillWidth: true
                                            text: capabilityCard.modelData.detail
                                            color: Theme.menuText
                                            font.pixelSize: Theme.fontBodySmallSize
                                            wrapMode: Text.WordWrap
                                        }

                                        UiText {
                                            Layout.fillWidth: true
                                            text: capabilityCard.modelData.capabilityClass.toUpperCase()
                                                + " / " + capabilityCard.modelData.provider
                                            color: Theme.menuMutedText
                                            font.pixelSize: Theme.fontCaptionSize
                                            font.letterSpacing: 0.5
                                            elide: Text.ElideRight
                                        }
                                    }
                                }

                                UiText {
                                    parent: capabilityList
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.margins: 20
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: capabilityList.count === 0
                                    text: root.settingsModel.discoveryState === "loading"
                                        ? "Discovering capabilities..."
                                        : root.settingsModel.discoveryState === "failure"
                                            ? root.settingsModel.message
                                            : "No capabilities reported for this section"
                                    color: root.settingsModel.discoveryState === "failure" ? Theme.danger : Theme.menuMutedText
                                    horizontalAlignment: Text.AlignHCenter
                                    wrapMode: Text.WordWrap
                                }
                            }

                            UiText {
                                Layout.fillWidth: true
                                visible: root.settingsModel.message.length > 0
                                text: root.settingsModel.message
                                color: root.settingsModel.discoveryState === "failure" ? Theme.danger : Theme.menuMutedText
                                font.pixelSize: Theme.fontBodySmallSize
                                elide: Text.ElideRight
                            }

                            UiText {
                                Layout.fillWidth: true
                                visible: root.settingsModel.previewKind.length > 0
                                text: "Preview reverts automatically unless explicitly kept"
                                color: Theme.warning
                                font.pixelSize: Theme.fontCaptionSize
                                font.bold: true
                                horizontalAlignment: Text.AlignRight
                            }
                        }
                    }
                }
            }
        }
    }
}
