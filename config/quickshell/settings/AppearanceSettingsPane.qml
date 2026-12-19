import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import qs.core

pragma ComponentBehavior: Bound

Flickable {
    id: root
    objectName: "appearanceSettingsPane"

    required property var appearanceModel
    required property var accessibilityModel
    required property var notificationModel
    required property var panelSettingsModel
    required property var capabilities
    required property var textScaleCapability
    required property var notificationCapability
    property bool windowVisible: false
    property string selectedThemeId: ""
    property string selectedWallpaperPath: ""
    property string selectedWallpaperFit: "fill"
    property string cycleIntervalUnit: "min"
    property string cycleIntervalInput: "5"
    property string cycleIntervalInputError: ""
    readonly property var cycleIntervalPresets: [
        { "seconds": 60, "label": "1m" },
        { "seconds": 300, "label": "5m" },
        { "seconds": 600, "label": "10m" },
        { "seconds": 900, "label": "15m" },
        { "seconds": 1800, "label": "30m" },
        { "seconds": 3600, "label": "1h" },
        { "seconds": 7200, "label": "2h" }
    ]

    function formatCycleInterval(seconds) {
        if (seconds >= 3600 && seconds % 3600 === 0) return (seconds / 3600) + "h";
        if (seconds >= 60 && seconds % 60 === 0) return (seconds / 60) + "m";
        return seconds + "s";
    }

    function applyCustomCycleInterval() {
        const raw = root.cycleIntervalInput.trim();
        if (!/^[0-9]+$/.test(raw)) {
            root.cycleIntervalInputError = "Enter a positive whole number";
            return;
        }
        const value = parseInt(raw, 10);
        if (!Number.isFinite(value) || value <= 0) {
            root.cycleIntervalInputError = "Enter a positive whole number";
            return;
        }
        const seconds = root.cycleIntervalUnit === "min" ? value * 60 : value;
        if (seconds < 10 || seconds > 86400) {
            root.cycleIntervalInputError = "Interval must be between 10 seconds and 24 hours";
            return;
        }
        root.cycleIntervalInputError = "";
        root.appearanceModel.setWallpaperCycle(root.appearanceModel.wallpaperCycleEnabled, seconds);
    }

    function syncCycleIntervalInput() {
        const seconds = root.appearanceModel.wallpaperCycleIntervalSeconds;
        if (seconds >= 60 && seconds % 60 === 0) {
            root.cycleIntervalUnit = "min";
            root.cycleIntervalInput = String(seconds / 60);
        } else {
            root.cycleIntervalUnit = "sec";
            root.cycleIntervalInput = String(seconds);
        }
    }
    readonly property var selectedTheme: root.appearanceModel.themeById(root.selectedThemeId)
    readonly property bool appearanceBusy: root.appearanceModel.busy
        || root.appearanceModel.wallpaperBusy || root.appearanceModel.fontBusy
        || root.appearanceModel.personalizationBusy
    readonly property bool wallpaperControlsBusy: root.appearanceBusy
        || root.appearanceModel.wallpaperStatusBusy
    readonly property bool wallpaperPreviewControlsBusy: root.appearanceBusy
        || root.appearanceModel.wallpaperPreviewActionBusy
    readonly property bool fontControlsBusy: root.appearanceBusy || root.appearanceModel.fontStatusBusy
        || root.appearanceModel.wallpaperStatusBusy
    readonly property bool personalizationActionsReady:
        root.appearanceModel.personalizationMutationState === "available"
        && !root.appearanceModel.personalizationStatusBusy
        && root.appearanceModel.previewState === "none"
        && root.appearanceModel.recoveryState === "none"
    readonly property bool personalizationDelegatesReady:
        !root.appearanceModel.personalizationStatusBusy
        && root.appearanceModel.previewState === "none"
        && root.appearanceModel.recoveryState === "none"
    readonly property var accessibilityCapabilities: root.capabilities.filter(function(capability) {
        return capability.id.indexOf("accessibility-") === 0
            && capability.id !== "accessibility-input"
            && capability.id !== "accessibility-text-scale"
            && capability.id !== "accessibility-contrast"
            && capability.id !== "accessibility-reduced-motion"
            && capability.id !== "accessibility-notifications";
    })
    readonly property var additionalCapabilities: root.capabilities.filter(function(capability) {
        return capability.id.indexOf("accessibility-") !== 0;
    })
    contentWidth: width
    contentHeight: content.implicitHeight
    flickableDirection: Flickable.VerticalFlick
    boundsBehavior: Flickable.StopAtBounds
    Controls.ScrollBar.vertical: Controls.ScrollBar {}
    clip: true

    function statusColor(state) {
        if (state === "available") return Theme.success;
        if (state === "partial" || state === "restricted") return Theme.warning;
        if (state === "unavailable" || state === "failed") return Theme.danger;
        return Theme.menuMutedText;
    }

    function displayName(value) {
        if (!value || value.length === 0) return "Unknown";
        return value.charAt(0).toUpperCase() + value.substring(1).replace(/-/g, " ");
    }

    function ensureSelection() {
        if (root.appearanceModel.themeById(root.selectedThemeId)) return;
        let preferred = root.appearanceModel.activeTheme;
        if (!root.appearanceModel.themeById(preferred))
            preferred = root.appearanceModel.resolvedTheme;
        if (root.appearanceModel.themeById(preferred)) root.selectedThemeId = preferred;
        else if (root.appearanceModel.themes.length > 0)
            root.selectedThemeId = root.appearanceModel.themes[0].id;
    }

    function ensureWallpaperSelection() {
        for (const candidate of root.appearanceModel.wallpaperCandidates) {
            if (candidate.token === root.selectedWallpaperPath) return;
        }
        const preferred = root.appearanceModel.wallpaperPath;
        for (const candidate of root.appearanceModel.wallpaperCandidates) {
            if (candidate.token === preferred) {
                root.selectedWallpaperPath = preferred;
                root.selectedWallpaperFit = root.appearanceModel.wallpaperFit;
                return;
            }
        }
        if (root.appearanceModel.wallpaperCandidates.length > 0)
            root.selectedWallpaperPath = root.appearanceModel.wallpaperCandidates[0].token;
        else root.selectedWallpaperPath = "";
        if (root.appearanceModel.validWallpaperFit(root.appearanceModel.wallpaperFit))
            root.selectedWallpaperFit = root.appearanceModel.wallpaperFit;
    }

    function wallpaperSelectionAvailable() {
        for (const candidate of root.appearanceModel.wallpaperCandidates) {
            if (candidate.token === root.selectedWallpaperPath) return true;
        }
        return false;
    }

    function wallpaperEmptyDetail() {
        if (!root.appearanceModel.inventoryParsed
                || root.appearanceModel.inventoryProviderState === "unavailable")
            return root.appearanceModel.inventoryProviderDetail;
        const selection = root.appearanceModel.inventorySelections.wallpaper;
        if (!selection) return "Wallpaper inventory did not return a selection record";
        if (selection.state === "unavailable"
                || selection.detail === "Wallpaper candidate discovery did not complete")
            return selection.detail;
        let detail = "No supported images were found in ~/Pictures/backgrounds.";
        if (selection.state !== "available") detail += " " + selection.detail + ".";
        if (root.appearanceModel.inventoryWatchState === "available")
            return detail + " Add an AVIF, BMP, GIF, JPEG, PNG, SVG, or WebP image and this list will update while Appearance is open.";
        return detail + " " + root.appearanceModel.inventoryWatchDetail
            + ". Add an image, then use Refresh to update this list.";
    }

    function syncWallpaperSelection() {
        const preferred = root.appearanceModel.wallpaperPath;
        for (const candidate of root.appearanceModel.wallpaperCandidates) {
            if (candidate.token === preferred) {
                root.selectedWallpaperPath = preferred;
                if (root.appearanceModel.validWallpaperFit(root.appearanceModel.wallpaperFit))
                    root.selectedWallpaperFit = root.appearanceModel.wallpaperFit;
                return;
            }
        }
        root.ensureWallpaperSelection();
    }

    function followLabel(capability, option) {
        if (option === "follow-theme") return "Following the selected DWM theme";
        if (option === "follow-system") return "Following the system setting";
        if (option === "unknown") return "Saved preference needs repair";
        return "Saved override: " + option;
    }

    onVisibleChanged: if (visible) {
        root.ensureSelection();
        root.ensureWallpaperSelection();
    }
    Component.onCompleted: {
        root.ensureSelection();
        root.ensureWallpaperSelection();
        root.syncCycleIntervalInput();
    }

    Connections {
        target: root.appearanceModel
        function onThemesChanged() { root.ensureSelection(); }
        function onWallpaperCandidatesChanged() { root.ensureWallpaperSelection(); }
        function onWallpaperPathChanged() { root.syncWallpaperSelection(); }
        function onWallpaperFitChanged() {
            if (root.selectedWallpaperPath === root.appearanceModel.wallpaperPath
                    && root.appearanceModel.validWallpaperFit(root.appearanceModel.wallpaperFit))
                root.selectedWallpaperFit = root.appearanceModel.wallpaperFit;
        }
    }

    component StatusCard: Rectangle {
        id: statusCard
        required property string label
        required property string statusState
        required property string detail
        property string value: ""

        Layout.fillWidth: true
        Layout.preferredHeight: Math.max(70, statusColumn.implicitHeight + Theme.spacingLg * 2)
        color: Theme.controlNormalFill
        border.color: root.statusColor(statusState)
        border.width: Theme.controlBorderWidth
        radius: Theme.controlRadius

        ColumnLayout {
            id: statusColumn
            anchors.fill: parent
            anchors.margins: Theme.spacingLg
            spacing: Theme.spacingXs

            RowLayout {
                Layout.fillWidth: true
                UiText {
                    Layout.fillWidth: true
                    text: statusCard.label
                    color: Theme.controlNormalText
                    font.bold: true
                    elide: Text.ElideRight
                }
                UiText {
                    visible: statusCard.value.length > 0
                    Layout.maximumWidth: Math.max(120, statusCard.width * 0.45)
                    text: statusCard.value
                    color: root.statusColor(statusCard.statusState)
                    font.bold: true
                    elide: Text.ElideRight
                }
            }
            UiText {
                Layout.fillWidth: true
                text: statusCard.detail
                color: Theme.menuMutedText
                wrapMode: Text.WordWrap
            }
        }
    }

    component AccessibilityToggle: Rectangle {
        id: accessibilityToggle
        required property string title
        required property string detail
        required property string setting
        required property string enabledValue
        required property string disabledValue
        required property bool checked

        Layout.fillWidth: true
        Layout.preferredHeight: Math.max(64,
            accessibilityToggleContent.implicitHeight + Theme.spacingLg * 2)
        color: Theme.controlNormalFill
        border.color: Theme.controlNormalBorder
        border.width: Theme.controlBorderWidth
        radius: Theme.controlRadius

        RowLayout {
            id: accessibilityToggleContent
            anchors.fill: parent
            anchors.margins: Theme.spacingLg
            spacing: Theme.spacingLg

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingXs

                UiText {
                    Layout.fillWidth: true
                    text: accessibilityToggle.title
                    color: Theme.controlNormalText
                    font.bold: true
                    wrapMode: Text.WordWrap
                }

                UiText {
                    Layout.fillWidth: true
                    text: accessibilityToggle.detail
                    color: Theme.menuMutedText
                    wrapMode: Text.WordWrap
                }
            }

            PanelToggleSwitch {
                checked: accessibilityToggle.checked
                busy: root.accessibilityModel.busy
                enabled: root.accessibilityModel.mutationReady
                accessibleName: accessibilityToggle.title
                accessibleDescription: accessibilityToggle.detail
                onToggled: root.accessibilityModel.setSetting(
                    accessibilityToggle.setting,
                    accessibilityToggle.checked ? accessibilityToggle.disabledValue
                        : accessibilityToggle.enabledValue)
            }
        }
    }

    component NotificationTimeoutComboBox: Controls.ComboBox {
        id: notificationTimeoutCombo

        readonly property var timeoutValues: root.notificationModel.popupTimeoutOptions

        Layout.preferredWidth: 150
        implicitHeight: Theme.controlHeight
        activeFocusOnTab: enabled
        model: notificationTimeoutCombo.timeoutValues.map(function(value) {
            return (value / 1000) + " seconds";
        })
        currentIndex: notificationTimeoutCombo.timeoutValues.indexOf(
            root.notificationModel.popupTimeoutMs)
        font.family: Theme.fontFamily
        font.pixelSize: Theme.inputFontSize
        palette.button: Theme.controlNormalFill
        palette.buttonText: Theme.controlNormalText
        palette.base: Theme.popupBackground
        palette.window: Theme.popupBackground
        palette.text: Theme.popupText
        palette.highlight: Theme.controlSelectedFill
        palette.highlightedText: Theme.controlSelectedText
        Accessible.name: "Notification popup duration"
        Accessible.description: "Choose how long non-critical notification popups remain visible"
        onActivated: index => root.notificationModel.setPopupTimeout(
            notificationTimeoutCombo.timeoutValues[index])

        delegate: Controls.ItemDelegate {
            required property var modelData
            required property int index

            width: notificationTimeoutCombo.width
            text: modelData
            font: notificationTimeoutCombo.font
            highlighted: notificationTimeoutCombo.highlightedIndex === index
            hoverEnabled: notificationTimeoutCombo.hoverEnabled
        }
    }

    component PersonalizationControl: ColumnLayout {
        id: personalizationControl
        required property string capability
        required property string title
        required property string resetLabel
        required property var candidates
        property var capabilityGate: null
        property bool advancedEditor: false
        property string selectedValue: ""
        readonly property string submissionValue: capability === "font"
            ? selectedValue.trim() : selectedValue
        property bool selectionDirty: false
        property string lastSavedOption: ""
        readonly property var selection: root.appearanceModel.personalizationSelection(
            personalizationControl.capability)
        readonly property var readiness: root.appearanceModel.personalizationReadiness(
            personalizationControl.capability)
        readonly property var inventorySelection: root.appearanceModel.inventorySelection(
            personalizationControl.capability)
        readonly property bool gateAllowsActions: personalizationControl.capabilityGate === null
            || personalizationControl.capabilityGate.status === "available"
            || personalizationControl.capabilityGate.status === "partial"
        readonly property string effectiveState: personalizationControl.gateAllowsActions
            ? root.appearanceModel.personalizationEffectiveState(personalizationControl.capability)
            : personalizationControl.capabilityGate.status
        readonly property string effectiveDetail: personalizationControl.gateAllowsActions
            ? root.appearanceModel.personalizationEffectiveDetail(personalizationControl.capability)
            : personalizationControl.capabilityGate.detail
        readonly property var delegateRecord: root.appearanceModel.personalizationDelegates[
            personalizationControl.capability] || ({ "state": "unavailable", "tool": "",
                "detail": "No trusted advanced editor is installed" })

        Layout.fillWidth: true
        spacing: Theme.spacingSm

        function candidateAvailable(value) {
            if (personalizationControl.capability === "font")
                return root.appearanceModel.validInventoryField(value, false);
            for (const candidate of personalizationControl.candidates) {
                if (candidate.token === value && candidate.state === "available") return true;
            }
            return false;
        }

        function syncSelection() {
            const savedOptionChanged = personalizationControl.lastSavedOption.length > 0
                && personalizationControl.lastSavedOption !== personalizationControl.selection.option;
            personalizationControl.lastSavedOption = personalizationControl.selection.option;
            if (personalizationControl.selectionDirty && !savedOptionChanged
                    && personalizationControl.candidateAvailable(
                        personalizationControl.selectedValue)) return;
            personalizationControl.selectionDirty = false;
            let preferred = personalizationControl.selection.option;
            if (personalizationControl.capability === "font" && preferred === "follow-system")
                preferred = root.appearanceModel.fontDescriptionFamily(
                    personalizationControl.selection.value);
            if (preferred === "follow-system" || preferred === "follow-theme"
                    || preferred === "unknown") preferred = personalizationControl.selection.value;
            if (personalizationControl.candidateAvailable(preferred)) {
                personalizationControl.selectedValue = preferred;
                return;
            }
            if (!personalizationControl.candidateAvailable(personalizationControl.selectedValue))
                personalizationControl.selectedValue = "";
        }

        onSelectionChanged: syncSelection()
        onInventorySelectionChanged: syncSelection()
        onCandidatesChanged: syncSelection()
        Component.onCompleted: syncSelection()

        SectionLabel { label: personalizationControl.title }

        StatusCard {
            label: personalizationControl.title
            statusState: personalizationControl.effectiveState
            value: personalizationControl.selection.value.length > 0
                ? personalizationControl.selection.value : "Unavailable"
            detail: personalizationControl.effectiveDetail + " / "
                + root.followLabel(personalizationControl.capability,
                    personalizationControl.selection.option)
        }

        Rectangle {
            visible: personalizationControl.capability === "font"
            Layout.fillWidth: true
            Layout.preferredHeight: Math.max(Theme.controlHeight, fontInput.implicitHeight + Theme.scaledSize(14))
            color: Theme.controlNormalFill
            border.color: fontInput.activeFocus ? Theme.controlFocusBorder : Theme.controlNormalBorder
            border.width: Theme.controlBorderWidth
            radius: Theme.controlRadius

            TextInput {
                id: fontInput
                anchors.fill: parent
                anchors.margins: Theme.scaledSize(7)
                text: personalizationControl.selectedValue
                color: Theme.textStrong
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontBodySize
                activeFocusOnTab: true
                selectByMouse: true
                verticalAlignment: TextInput.AlignVCenter
                Accessible.name: "Font family"
                Accessible.description: "Enter an installed font family or choose a suggestion below"
                onTextEdited: {
                    personalizationControl.selectedValue = text;
                    personalizationControl.selectionDirty = true;
                }
            }
        }

        Flow {
            Layout.fillWidth: true
            spacing: Theme.spacingSm

            Repeater {
                model: personalizationControl.candidates
                delegate: ShellButton {
                    id: personalizationButton
                    required property var modelData
                    label: personalizationButton.modelData.label
                        + (personalizationButton.modelData.token
                            === personalizationControl.selectedValue ? " / Selected" : "")
                        + (personalizationButton.modelData.token
                            === personalizationControl.selection.option ? " / Saved" : "")
                    enabled: personalizationControl.gateAllowsActions && !root.appearanceBusy
                        && personalizationButton.modelData.state === "available"
                    onActivated: {
                        personalizationControl.selectedValue = personalizationButton.modelData.token;
                        personalizationControl.selectionDirty = true;
                    }
                }
            }
        }

        UiText {
            Layout.fillWidth: true
            visible: personalizationControl.readiness.apply !== "available"
                || personalizationControl.readiness.reset !== "available"
            text: personalizationControl.readiness.detail
            color: Theme.menuMutedText
            wrapMode: Text.WordWrap
        }

        UiText {
            Layout.fillWidth: true
            visible: personalizationControl.candidates.length === 0
            text: root.appearanceModel.inventoryProviderState === "unavailable"
                ? root.appearanceModel.inventoryProviderDetail
                : "No supported choices are installed for this capability."
            color: Theme.menuMutedText
            wrapMode: Text.WordWrap
        }

        Flow {
            Layout.fillWidth: true
            spacing: Theme.spacingSm
            ShellButton {
                label: "Apply " + personalizationControl.title.toLowerCase()
                enabled: root.personalizationActionsReady
                    && personalizationControl.gateAllowsActions
                    && root.appearanceModel.personalizationApplyReady(
                        personalizationControl.capability)
                    && personalizationControl.candidateAvailable(
                        personalizationControl.submissionValue) && !root.appearanceBusy
                onActivated: root.appearanceModel.applyPersonalization(
                    personalizationControl.capability, personalizationControl.submissionValue)
            }
            ShellButton {
                label: personalizationControl.resetLabel
                enabled: root.personalizationActionsReady
                    && personalizationControl.gateAllowsActions
                    && root.appearanceModel.personalizationResetReady(
                        personalizationControl.capability)
                    && !root.appearanceBusy
                onActivated: {
                    personalizationControl.selectionDirty = false;
                    root.appearanceModel.resetPersonalization(personalizationControl.capability);
                }
            }
            ShellButton {
                visible: personalizationControl.advancedEditor
                    && personalizationControl.delegateRecord.state === "available"
                label: personalizationControl.delegateRecord.tool.length > 0
                    ? "Open " + personalizationControl.delegateRecord.tool : "Open advanced editor"
                enabled: root.personalizationDelegatesReady && !root.appearanceBusy
                onActivated: root.appearanceModel.delegatePersonalization(
                    personalizationControl.capability)
            }
        }

        StatusCard {
            visible: personalizationControl.advancedEditor
                && personalizationControl.delegateRecord.state !== "available"
            label: "Advanced " + personalizationControl.title + " editing"
            statusState: "unavailable"
            value: "Optional"
            detail: personalizationControl.delegateRecord.detail
        }

        Connections {
            target: root.appearanceModel
            function onPersonalizationBusyChanged() {
                if (!root.appearanceModel.personalizationBusy
                        && root.appearanceModel.personalizationActionSucceeded
                        && root.appearanceModel.personalizationActionKind !== "delegate"
                        && root.appearanceModel.personalizationActionCapability
                            === personalizationControl.capability) {
                    personalizationControl.selectionDirty = false;
                    personalizationControl.syncSelection();
                }
            }
        }
    }

    ColumnLayout {
        id: content
        width: root.width
        spacing: Theme.spacingLg

        RowLayout {
            Layout.fillWidth: true
            UiText {
                Layout.fillWidth: true
                text: root.appearanceModel.applicationState === "available"
                    ? "Selected appearance is fully applied"
                    : root.appearanceModel.applicationState === "partial"
                        ? "Selected appearance is only partially applied"
                        : root.appearanceModel.providerDetail
                color: root.statusColor(root.appearanceModel.applicationState)
                font.bold: true
                elide: Text.ElideRight
            }
            ShellButton {
                label: root.appearanceBusy ? "Working..." : "Refresh"
                enabled: !root.appearanceBusy
                onActivated: root.appearanceModel.refreshAll(true)
            }
        }

        UiText {
            Layout.fillWidth: true
            visible: root.appearanceModel.message.length > 0
            text: root.appearanceModel.message
            color: root.appearanceModel.messageSeverity === "success" ? Theme.success
                : root.appearanceModel.messageSeverity === "warning" ? Theme.warning
                    : root.appearanceModel.messageSeverity === "danger" ? Theme.danger
                        : Theme.menuMutedText
            wrapMode: Text.WordWrap
        }

        StatusCard {
            visible: !root.appearanceModel.mutationReady
            label: "Theme changes are read-only"
            statusState: "restricted"
            value: "Protected"
            detail: "Inventory and active colors remain available, but a theme source or integration path failed ownership, link, or atomic-update safety checks."
        }

        StatusCard {
            visible: root.appearanceModel.recoveryState === "available"
            label: "Interrupted theme transaction"
            statusState: "failed"
            value: root.appearanceModel.recoveryAction
            detail: "Recovery is available for " + root.appearanceModel.recoveryTheme
        }

        RowLayout {
            Layout.fillWidth: true
            visible: root.appearanceModel.recoveryState === "available"
            ShellButton {
                label: root.appearanceBusy ? "Recovering..." : "Restore previous state"
                enabled: !root.appearanceBusy
                onActivated: root.appearanceModel.recover()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            visible: root.appearanceModel.previewState !== "none"
            Layout.preferredHeight: previewColumn.implicitHeight + Theme.spacingLg * 2
            color: Theme.controlNormalFill
            border.color: root.appearanceModel.previewState === "failed" ? Theme.danger : Theme.warning
            border.width: Theme.controlFocusBorderWidth
            radius: Theme.controlRadius

            ColumnLayout {
                id: previewColumn
                anchors.fill: parent
                anchors.margins: Theme.spacingLg
                spacing: Theme.spacingSm

                UiText {
                    Layout.fillWidth: true
                    text: root.appearanceModel.previewState === "failed"
                        ? "Preview rollback needs attention"
                        : "Previewing " + root.appearanceModel.previewTheme
                            + " / " + root.appearanceModel.previewRemaining + "s remaining"
                    color: root.appearanceModel.previewState === "failed" ? Theme.danger : Theme.warning
                    font.bold: true
                    wrapMode: Text.WordWrap
                }
                UiText {
                    Layout.fillWidth: true
                    text: root.appearanceModel.previewDetail
                    color: Theme.menuText
                    wrapMode: Text.WordWrap
                }
                RowLayout {
                    ShellButton {
                        visible: root.appearanceModel.previewState === "active"
                        label: "Keep theme"
                        enabled: !root.appearanceBusy
                        onActivated: root.appearanceModel.keepPreview()
                    }
                    ShellButton {
                        label: "Restore previous"
                        enabled: !root.appearanceBusy
                        onActivated: root.appearanceModel.revertPreview()
                    }
                    ShellButton {
                        visible: root.appearanceModel.previewState === "failed"
                        label: "Accept external state"
                        danger: true
                        enabled: !root.appearanceBusy
                        onActivated: root.appearanceModel.abandonPreview()
                    }
                }
            }
        }

        SectionLabel { label: "Themes" }

        Flow {
            Layout.fillWidth: true
            spacing: Theme.spacingSm

            Repeater {
                model: root.appearanceModel.themes
                delegate: ShellButton {
                    id: themeButton
                    required property var modelData
                    label: root.displayName(themeButton.modelData.id)
                        + (themeButton.modelData.id === root.selectedThemeId ? " / Selected" : "")
                        + (themeButton.modelData.id === root.appearanceModel.activeTheme ? " / Active" : "")
                    enabled: themeButton.modelData.valid && !root.appearanceBusy
                    onActivated: root.selectedThemeId = themeButton.modelData.id
                }
            }
        }

        StatusCard {
            visible: root.selectedTheme !== null
            label: root.selectedTheme ? root.displayName(root.selectedTheme.id) : "Theme"
            statusState: root.selectedTheme && root.selectedTheme.valid ? "available" : "unavailable"
            value: root.selectedTheme && root.selectedTheme.dark ? "Dark" : "Light"
            detail: root.selectedTheme ? root.selectedTheme.detail
                + " / GTK: " + root.selectedTheme.gtkTheme : "Select a theme"
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingSm
            ShellButton {
                label: "Preview for 30 seconds"
                enabled: root.appearanceModel.mutationReady && root.selectedTheme !== null
                    && root.selectedTheme.valid && root.selectedTheme.mutable
                    && !root.appearanceBusy
                    && root.appearanceModel.previewState === "none"
                    && root.appearanceModel.recoveryState === "none"
                onActivated: root.appearanceModel.startPreview(root.selectedThemeId)
            }
            ShellButton {
                label: "Apply"
                enabled: root.appearanceModel.mutationReady && root.selectedTheme !== null
                    && root.selectedTheme.valid && root.selectedTheme.mutable
                    && !root.appearanceBusy
                    && root.appearanceModel.previewState === "none"
                    && root.appearanceModel.recoveryState === "none"
                onActivated: root.appearanceModel.applyTheme(root.selectedThemeId)
            }
            ShellButton {
                label: "Reset to managed default"
                enabled: root.appearanceModel.mutationReady && !root.appearanceBusy
                    && root.appearanceModel.previewState === "none"
                    && root.appearanceModel.recoveryState === "none"
                onActivated: root.appearanceModel.resetTheme()
            }
        }

        SectionLabel { label: "Wallpaper" }

        StatusCard {
            label: "Configured wallpaper"
            statusState: root.appearanceModel.wallpaperState
            value: root.appearanceModel.wallpaperFit
            detail: root.appearanceModel.wallpaperDetail
                + (root.appearanceModel.wallpaperPath.length > 0
                    ? " / " + root.appearanceModel.wallpaperPath : "")
        }

        StatusCard {
            visible: root.appearanceModel.wallpaperProviderState !== "available"
            label: "Wallpaper provider"
            statusState: root.appearanceModel.wallpaperProviderState
            value: root.appearanceModel.wallpaperProviderState
            detail: root.appearanceModel.wallpaperProviderDetail
        }

        StatusCard {
            visible: !root.appearanceModel.wallpaperMutationReady
            label: "Wallpaper apply and preview unavailable"
            statusState: "restricted"
            value: root.appearanceModel.wallpaperResetReady ? "Reset available" : "Protected"
            detail: root.appearanceModel.wallpaperMutationDetail
        }

        Rectangle {
            Layout.fillWidth: true
            visible: root.appearanceModel.wallpaperPreviewState !== "none"
            Layout.preferredHeight: wallpaperPreviewColumn.implicitHeight + Theme.spacingLg * 2
            color: Theme.controlNormalFill
            border.color: root.appearanceModel.wallpaperPreviewState === "failed"
                ? Theme.danger : Theme.warning
            border.width: Theme.controlFocusBorderWidth
            radius: Theme.controlRadius

            ColumnLayout {
                id: wallpaperPreviewColumn
                anchors.fill: parent
                anchors.margins: Theme.spacingLg
                spacing: Theme.spacingSm

                UiText {
                    Layout.fillWidth: true
                    text: root.appearanceModel.wallpaperPreviewState === "failed"
                        ? "Wallpaper preview recovery needs attention"
                        : "Wallpaper preview / " + root.appearanceModel.wallpaperPreviewRemaining
                            + "s remaining / " + root.appearanceModel.wallpaperPreviewFit
                    color: root.appearanceModel.wallpaperPreviewState === "failed"
                        ? Theme.danger : Theme.warning
                    font.bold: true
                    wrapMode: Text.WordWrap
                }
                UiText {
                    Layout.fillWidth: true
                    text: root.appearanceModel.wallpaperPreviewDetail
                        + (root.appearanceModel.wallpaperPreviewPath.length > 0
                            ? " / " + root.appearanceModel.wallpaperPreviewPath : "")
                    color: Theme.menuText
                    wrapMode: Text.WordWrap
                }
                RowLayout {
                    ShellButton {
                        visible: root.appearanceModel.wallpaperPreviewState === "active"
                        label: "Keep wallpaper"
                        enabled: !root.wallpaperPreviewControlsBusy
                        onActivated: root.appearanceModel.keepWallpaperPreview()
                    }
                    ShellButton {
                        label: "Restore configured"
                        visible: root.appearanceModel.wallpaperPreviewToken.length > 0
                        enabled: root.appearanceModel.wallpaperPreviewState === "active"
                            ? !root.wallpaperPreviewControlsBusy : !root.wallpaperControlsBusy
                        onActivated: root.appearanceModel.revertWallpaperPreview()
                    }
                    ShellButton {
                        visible: root.appearanceModel.wallpaperPreviewState === "failed"
                            && root.appearanceModel.wallpaperPreviewToken.length > 0
                        label: "Use current configuration"
                        danger: true
                        enabled: !root.wallpaperControlsBusy
                        onActivated: root.appearanceModel.abandonWallpaperPreview()
                    }
                    ShellButton {
                        visible: root.appearanceModel.wallpaperPreviewState === "failed"
                        label: "Repair wallpaper state"
                        enabled: !root.wallpaperControlsBusy
                        onActivated: root.appearanceModel.reconcileWallpaperPreview()
                    }
                }
            }
        }

        UiText {
            Layout.fillWidth: true
            visible: root.appearanceModel.wallpaperCandidates.length === 0
            text: root.wallpaperEmptyDetail()
            color: Theme.menuMutedText
            wrapMode: Text.WordWrap
        }

        Flow {
            Layout.fillWidth: true
            spacing: Theme.spacingSm

            Repeater {
                model: root.appearanceModel.wallpaperCandidates
                delegate: ShellButton {
                    id: wallpaperButton
                    required property var modelData
                    label: wallpaperButton.modelData.label
                        + (wallpaperButton.modelData.token === root.selectedWallpaperPath
                            ? " / Selected" : "")
                        + (wallpaperButton.modelData.token === root.appearanceModel.wallpaperPath
                            ? " / Saved" : "")
                    enabled: !root.wallpaperControlsBusy
                    onActivated: root.selectedWallpaperPath = wallpaperButton.modelData.token
                }
            }
        }

        SectionLabel { label: "Fit mode" }

        Flow {
            Layout.fillWidth: true
            spacing: Theme.spacingSm

            Repeater {
                model: [
                    { "id": "fill", "label": "Fill" },
                    { "id": "max", "label": "Fit" },
                    { "id": "center", "label": "Center" },
                    { "id": "scale", "label": "Stretch" },
                    { "id": "tile", "label": "Tile" }
                ]
                delegate: ShellButton {
                    id: fitButton
                    required property var modelData
                    label: fitButton.modelData.label
                        + (fitButton.modelData.id === root.selectedWallpaperFit ? " / Selected" : "")
                    enabled: !root.wallpaperControlsBusy
                    onActivated: root.selectedWallpaperFit = fitButton.modelData.id
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingSm
            ShellButton {
                label: "Preview wallpaper for 30 seconds"
                enabled: root.appearanceModel.wallpaperMutationReady
                    && root.wallpaperSelectionAvailable() && !root.wallpaperControlsBusy
                    && root.appearanceModel.wallpaperPreviewState === "none"
                onActivated: root.appearanceModel.previewWallpaper(
                    root.selectedWallpaperPath, root.selectedWallpaperFit)
            }
            ShellButton {
                label: "Apply wallpaper"
                enabled: root.appearanceModel.wallpaperMutationReady
                    && root.wallpaperSelectionAvailable() && !root.wallpaperControlsBusy
                    && root.appearanceModel.wallpaperPreviewState === "none"
                onActivated: root.appearanceModel.applyWallpaper(
                    root.selectedWallpaperPath, root.selectedWallpaperFit)
            }
            ShellButton {
                label: "Reset wallpaper"
                enabled: root.appearanceModel.wallpaperResetReady && !root.wallpaperControlsBusy
                    && root.appearanceModel.wallpaperPreviewState === "none"
                onActivated: root.appearanceModel.resetWallpaper()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: cycleColumn.implicitHeight + Theme.spacingLg * 2
            color: Theme.controlNormalFill
            border.color: root.appearanceModel.wallpaperCycleEnabled
                ? Theme.controlSelectedBorder : Theme.controlNormalBorder
            border.width: Theme.controlBorderWidth
            radius: Theme.controlRadius

            ColumnLayout {
                id: cycleColumn
                anchors.fill: parent
                anchors.margins: Theme.spacingLg
                spacing: Theme.spacingMd

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingLg

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spacingXxs

                        UiText {
                            Layout.fillWidth: true
                            text: "Random wallpaper rotation"
                            color: Theme.controlNormalText
                            font.bold: true
                        }

                        UiText {
                            Layout.fillWidth: true
                            text: root.appearanceModel.wallpaperCycleEnabled
                                ? "Every " + root.formatCycleInterval(
                                    root.appearanceModel.wallpaperCycleIntervalSeconds)
                                    + (root.appearanceModel.wallpaperCycleLastPath.length > 0
                                        ? " / " + root.appearanceModel.wallpaperCycleLastPath.split("/").pop()
                                        : "")
                                : "Off / cycle all images in ~/Pictures/backgrounds"
                            color: Theme.menuMutedText
                            elide: Text.ElideRight
                        }
                    }

                    ShellButton {
                        label: "Next random"
                        enabled: !root.appearanceModel.wallpaperCycleBusy
                            && root.appearanceModel.wallpaperPreviewState === "none"
                            && root.appearanceModel.wallpaperCandidates.length > 0
                        onActivated: root.appearanceModel.cycleWallpaperNow()
                    }

                    PanelToggleSwitch {
                        checked: root.appearanceModel.wallpaperCycleEnabled
                        busy: root.appearanceModel.wallpaperCycleBusy
                        accessibleName: "Cycle wallpapers randomly"
                        accessibleDescription: "Rotate through installed wallpapers on the selected interval"
                        onToggled: root.appearanceModel.setWallpaperCycle(
                            !root.appearanceModel.wallpaperCycleEnabled,
                            root.appearanceModel.wallpaperCycleIntervalSeconds)
                    }
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: Theme.spacingSm

                    Repeater {
                        model: root.cycleIntervalPresets
                        delegate: ShellButton {
                            id: cyclePresetButton
                            required property var modelData
                            label: cyclePresetButton.modelData.label
                                + (root.appearanceModel.wallpaperCycleIntervalSeconds
                                    === cyclePresetButton.modelData.seconds ? " / Active" : "")
                            enabled: !root.appearanceModel.wallpaperCycleBusy
                            onActivated: {
                                root.cycleIntervalInputError = "";
                                root.appearanceModel.setWallpaperCycle(
                                    root.appearanceModel.wallpaperCycleEnabled,
                                    cyclePresetButton.modelData.seconds);
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingSm

                    UiText {
                        text: "Custom:"
                        color: Theme.menuMutedText
                    }

                    Rectangle {
                        Layout.preferredWidth: Theme.scaledSize(72)
                        Layout.preferredHeight: Theme.controlHeight
                        color: Theme.menuBackground
                        border.color: cycleIntervalField.activeFocus
                            ? Theme.controlFocusBorder : Theme.controlNormalBorder
                        border.width: Theme.controlBorderWidth
                        radius: Theme.controlRadius

                        TextInput {
                            id: cycleIntervalField
                            anchors.fill: parent
                            anchors.leftMargin: Theme.spacingMd
                            anchors.rightMargin: Theme.spacingMd
                            verticalAlignment: TextInput.AlignVCenter
                            color: Theme.textStrong
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontBodySize
                            text: root.cycleIntervalInput
                            inputMethodHints: Qt.ImhDigitsOnly
                            selectByMouse: true
                            clip: true
                            Accessible.name: "Wallpaper rotation interval"
                            onTextEdited: {
                                root.cycleIntervalInput = text;
                                root.cycleIntervalInputError = "";
                            }
                            onAccepted: root.applyCustomCycleInterval()
                        }
                    }

                    ShellButton {
                        label: root.cycleIntervalUnit === "min" ? "min" : "sec"
                        enabled: !root.appearanceModel.wallpaperCycleBusy
                        onActivated: root.cycleIntervalUnit = root.cycleIntervalUnit === "min" ? "sec" : "min"
                    }

                    ShellButton {
                        label: "Set interval"
                        enabled: !root.appearanceModel.wallpaperCycleBusy
                        onActivated: root.applyCustomCycleInterval()
                    }

                    Item { Layout.fillWidth: true }
                }

                UiText {
                    Layout.fillWidth: true
                    visible: root.cycleIntervalInputError.length > 0
                        || root.appearanceModel.wallpaperCycleError.length > 0
                    text: root.cycleIntervalInputError.length > 0
                        ? root.cycleIntervalInputError
                        : root.appearanceModel.wallpaperCycleError
                    color: Theme.danger
                    wrapMode: Text.WordWrap
                }
            }
        }

        Connections {
            target: root.appearanceModel
            function onWallpaperCycleIntervalSecondsChanged() {
                root.syncCycleIntervalInput();
            }
        }

        LayoutSettingsPane {
            Layout.fillWidth: true
            active: root.windowVisible && root.visible
        }

        SectionLabel { label: "Font and text size" }

        UiText {
            Layout.fillWidth: true
            text: "Choose one font and scale for the shell and desktop applications. Some applications need to be reopened to pick up changes."
            color: Theme.menuMutedText
            wrapMode: Text.WordWrap
        }

        PersonalizationControl {
            capability: "font"
            title: "Font"
            resetLabel: "Follow system font"
            candidates: root.appearanceModel.personalizationCandidates("font", 24)
        }

        PersonalizationControl {
            capability: "text-size"
            title: "Text size"
            resetLabel: "Follow system scale"
            candidates: root.appearanceModel.desktopTextScaleCandidates
            capabilityGate: root.textScaleCapability
        }

        Rectangle {
            Layout.fillWidth: true
            visible: root.appearanceModel.fontPreviewState !== "none"
            Layout.preferredHeight: fontPreviewColumn.implicitHeight + Theme.spacingLg * 2
            color: Theme.controlNormalFill
            border.color: root.appearanceModel.fontPreviewState === "failed"
                ? Theme.danger : Theme.warning
            border.width: Theme.controlFocusBorderWidth
            radius: Theme.controlRadius

            ColumnLayout {
                id: fontPreviewColumn
                anchors.fill: parent
                anchors.margins: Theme.spacingLg
                spacing: Theme.spacingSm

                UiText {
                    Layout.fillWidth: true
                    text: root.appearanceModel.fontPreviewState === "failed"
                        ? "Font preview recovery needs attention"
                        : "Font preview / " + root.appearanceModel.fontPreviewRemaining
                            + "s remaining / " + root.appearanceModel.fontPreviewFamily
                            + " / " + Math.round(root.appearanceModel.fontPreviewScale * 100) + "%"
                    color: root.appearanceModel.fontPreviewState === "failed"
                        ? Theme.danger : Theme.warning
                    font.bold: true
                    wrapMode: Text.WordWrap
                }
                UiText {
                    Layout.fillWidth: true
                    text: root.appearanceModel.fontPreviewDetail
                    color: Theme.menuText
                    wrapMode: Text.WordWrap
                }
                RowLayout {
                    ShellButton {
                        visible: root.appearanceModel.fontPreviewState === "active"
                        label: "Keep font"
                        enabled: !root.fontControlsBusy
                        onActivated: root.appearanceModel.keepFontPreview()
                    }
                    ShellButton {
                        label: "Restore previous"
                        enabled: !root.fontControlsBusy
                        onActivated: root.appearanceModel.revertFontPreview()
                    }
                    ShellButton {
                        visible: root.appearanceModel.fontPreviewState === "failed"
                        label: "Accept external state"
                        danger: true
                        enabled: !root.fontControlsBusy
                        onActivated: root.appearanceModel.abandonFontPreview()
                    }
                }
            }
        }

        SectionLabel { label: "Desktop applications" }

        StatusCard {
            visible: root.appearanceModel.personalizationProviderState !== "available"
                || root.appearanceModel.personalizationMutationState !== "available"
            label: "Desktop personalization"
            statusState: root.appearanceModel.personalizationMutationState !== "available"
                ? root.appearanceModel.personalizationMutationState
                : root.appearanceModel.personalizationProviderState
            value: root.appearanceModel.personalizationMutationState === "available"
                ? "Partially available" : "Protected"
            detail: root.appearanceModel.personalizationProviderState !== "available"
                ? root.appearanceModel.personalizationProviderDetail
                : root.appearanceModel.personalizationMutationDetail
        }

        RowLayout {
            Layout.fillWidth: true
            visible: root.appearanceModel.personalizationRepairState !== "unavailable"

            UiText {
                Layout.fillWidth: true
                text: root.appearanceModel.personalizationRepairDetail
                color: root.statusColor(root.appearanceModel.personalizationRepairState)
                wrapMode: Text.WordWrap
            }

            ShellButton {
                label: "Repair personalization state"
                enabled: root.appearanceModel.personalizationRepairState === "available"
                    && !root.appearanceBusy && !root.appearanceModel.personalizationStatusBusy
                    && root.appearanceModel.previewState === "none"
                    && root.appearanceModel.recoveryState === "none"
                onActivated: root.appearanceModel.repairPersonalization()
            }
        }

        PersonalizationControl {
            capability: "cursor"
            title: "Cursor theme"
            resetLabel: "Follow DWM theme"
            candidates: root.appearanceModel.personalizationCandidates("cursor", 24)
        }

        PersonalizationControl {
            capability: "icon"
            title: "Icon theme"
            resetLabel: "Follow system icons"
            candidates: root.appearanceModel.personalizationCandidates("icon", 24)
        }

        SectionLabel { label: "Accessibility" }

        UiText {
            Layout.fillWidth: true
            text: "Contrast and motion choices apply immediately and are saved for future sessions."
            color: Theme.menuMutedText
            wrapMode: Text.WordWrap
        }

        StatusCard {
            visible: root.accessibilityModel.providerState === "partial"
                || root.accessibilityModel.providerState === "unavailable"
                || !root.accessibilityModel.mutationReady
            label: "Managed-shell accessibility policy"
            statusState: root.accessibilityModel.providerState === "partial"
                    || root.accessibilityModel.providerState === "unavailable"
                ? root.accessibilityModel.providerState
                : root.accessibilityModel.mutationState
            value: root.accessibilityModel.providerState === "partial"
                ? "Safe defaults" : "Unavailable"
            detail: root.accessibilityModel.providerState === "partial"
                    || root.accessibilityModel.providerState === "unavailable"
                ? root.accessibilityModel.providerDetail
                : root.accessibilityModel.mutationDetail
        }

        AccessibilityToggle {
            title: "High contrast"
            detail: "Strengthen semantic borders and keep muted text at full foreground contrast."
            setting: "contrast"
            enabledValue: "high"
            disabledValue: "standard"
            checked: root.accessibilityModel.highContrast
        }

        AccessibilityToggle {
            title: "Reduced motion"
            detail: "Remove managed-shell transition durations without changing compositor policy."
            setting: "motion"
            enabledValue: "reduced"
            disabledValue: "full"
            checked: root.accessibilityModel.reducedMotion
        }

        RowLayout {
            Layout.fillWidth: true

            UiText {
                Layout.fillWidth: true
                text: root.accessibilityModel.message.length > 0
                    ? root.accessibilityModel.message
                    : root.accessibilityModel.mutationReady
                        ? root.accessibilityModel.providerDetail
                        : root.accessibilityModel.mutationDetail
                color: root.accessibilityModel.providerState === "unavailable"
                    ? Theme.danger : Theme.menuMutedText
                wrapMode: Text.WordWrap
            }

            ShellButton {
                label: "Reset contrast and motion"
                enabled: root.accessibilityModel.mutationReady
                    && !root.accessibilityModel.busy
                onActivated: root.accessibilityModel.reset()
            }
        }

        SectionLabel { label: "Notifications" }

        UiText {
            Layout.fillWidth: true
            text: "Do Not Disturb suppresses low and normal urgency popups while retaining history. Critical notifications always remain visible for ten seconds."
            color: Theme.menuMutedText
            wrapMode: Text.WordWrap
        }

        StatusCard {
            visible: root.notificationCapability.status !== "available"
                || (root.notificationModel.policyState !== "available"
                    && root.notificationModel.policyState !== "defaults")
            label: "Managed notification policy"
            statusState: root.notificationCapability.status !== "available"
                ? root.notificationCapability.status : root.notificationModel.policyState
            value: root.notificationCapability.status === "available"
                ? root.notificationModel.policyState : root.notificationCapability.status
            detail: root.notificationCapability.status !== "available"
                ? root.notificationCapability.detail : root.notificationModel.policyDetail
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.max(64,
                notificationToggleContent.implicitHeight + Theme.spacingLg * 2)
            color: Theme.controlNormalFill
            border.color: Theme.controlNormalBorder
            border.width: Theme.controlBorderWidth
            radius: Theme.controlRadius

            RowLayout {
                id: notificationToggleContent
                anchors.fill: parent
                anchors.margins: Theme.spacingLg
                spacing: Theme.spacingLg

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingXs

                    UiText {
                        Layout.fillWidth: true
                        text: "Do Not Disturb"
                        color: Theme.controlNormalText
                        font.bold: true
                    }

                    UiText {
                        Layout.fillWidth: true
                        text: "Keep non-critical notifications in history without showing popups."
                        color: Theme.menuMutedText
                        wrapMode: Text.WordWrap
                    }
                }

                PanelToggleSwitch {
                    visible: root.notificationCapability.status === "available"
                    checked: root.notificationModel.doNotDisturb
                    enabled: root.notificationCapability.status === "available"
                        && root.notificationModel.policyMutationReady
                    accessibleName: "Do Not Disturb"
                    accessibleDescription: "Suppress non-critical notification popups while preserving history"
                    onToggled: root.notificationModel.setDoNotDisturb(
                        !root.notificationModel.doNotDisturb)
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingXs

                UiText {
                    Layout.fillWidth: true
                    text: "Popup duration"
                    color: Theme.controlNormalText
                    font.bold: true
                }

                UiText {
                    Layout.fillWidth: true
                    text: "Applies to low and normal urgency notifications."
                    color: Theme.menuMutedText
                    wrapMode: Text.WordWrap
                }
            }

            NotificationTimeoutComboBox {
                visible: root.notificationCapability.status === "available"
                enabled: root.notificationCapability.status === "available"
                    && root.notificationModel.policyMutationReady
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: root.notificationCapability.status === "available"

            UiText {
                Layout.fillWidth: true
                text: root.notificationModel.policyDetail
                color: root.notificationModel.policyState === "unavailable"
                    ? Theme.danger : Theme.menuMutedText
                wrapMode: Text.WordWrap
            }

            ShellButton {
                visible: root.notificationCapability.status === "available"
                label: root.notificationModel.policyState === "unavailable"
                    ? "Retry notification reset" : "Reset notifications"
                enabled: root.notificationCapability.status === "available"
                    && root.notificationModel.policyResetReady
                onActivated: root.notificationModel.resetPolicy()
            }
        }

        Repeater {
            model: root.accessibilityCapabilities
            delegate: StatusCard {
                id: accessibilityCard
                required property var modelData
                label: accessibilityCard.modelData.label
                statusState: accessibilityCard.modelData.status
                value: accessibilityCard.modelData.status
                detail: accessibilityCard.modelData.detail
            }
        }

        SectionLabel { label: "Panel widgets" }

        StatusCard {
            visible: root.panelSettingsModel.providerState !== "available"
                && root.panelSettingsModel.providerState !== "defaults"
            label: "Panel visibility"
            statusState: root.panelSettingsModel.providerState
            value: "Using safe defaults"
            detail: root.panelSettingsModel.providerDetail
        }

        UiText {
            Layout.fillWidth: true
            text: "These choices apply to every monitor and persist for future shell sessions."
            color: Theme.menuMutedText
            wrapMode: Text.WordWrap
        }

        Repeater {
            model: root.panelSettingsModel.widgets

            delegate: Rectangle {
                id: panelWidgetRow
                required property var modelData

                Layout.fillWidth: true
                Layout.preferredHeight: Theme.scaledSize(48)
                color: Theme.controlNormalFill
                border.color: Theme.controlNormalBorder
                border.width: Theme.controlBorderWidth
                radius: Theme.controlRadius

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacingLg
                    anchors.rightMargin: Theme.spacingLg

                    UiText {
                        Layout.fillWidth: true
                        text: panelWidgetRow.modelData.label
                        color: Theme.menuText
                    }

                    PanelToggleSwitch {
                        checked: root.panelSettingsModel.widgetEnabled(panelWidgetRow.modelData.id)
                        busy: root.panelSettingsModel.busy
                        enabled: root.panelSettingsModel.mutationReady
                        accessibleName: panelWidgetRow.modelData.label
                        accessibleDescription: "Show this widget in the managed panel"
                        onToggled: root.panelSettingsModel.toggleWidget(panelWidgetRow.modelData.id)
                    }
                }
            }
        }

        Repeater {
            model: root.panelSettingsModel.options

            delegate: Rectangle {
                id: panelOptionRow
                required property var modelData

                Layout.fillWidth: true
                Layout.preferredHeight: Theme.scaledSize(48)
                color: Theme.controlNormalFill
                border.color: Theme.controlNormalBorder
                border.width: Theme.controlBorderWidth
                radius: Theme.controlRadius

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacingLg
                    anchors.rightMargin: Theme.spacingLg

                    UiText {
                        Layout.fillWidth: true
                        text: panelOptionRow.modelData.label
                        color: Theme.menuText
                    }

                    PanelToggleSwitch {
                        checked: root.panelSettingsModel.optionEnabled(panelOptionRow.modelData.id)
                        busy: root.panelSettingsModel.busy
                        enabled: root.panelSettingsModel.mutationReady
                        accessibleName: panelOptionRow.modelData.label
                        accessibleDescription: "Change how the managed panel shows this item"
                        onToggled: root.panelSettingsModel.toggleOption(panelOptionRow.modelData.id)
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true

            UiText {
                Layout.fillWidth: true
                text: root.panelSettingsModel.message.length > 0
                        && !root.panelSettingsModel.actionSucceeded
                    ? root.panelSettingsModel.message
                    : root.panelSettingsModel.providerState !== "available"
                        && root.panelSettingsModel.providerState !== "defaults"
                        ? root.panelSettingsModel.providerDetail
                        : root.panelSettingsModel.message.length > 0
                            ? root.panelSettingsModel.message : root.panelSettingsModel.providerDetail
                color: root.panelSettingsModel.providerState === "unavailable"
                    ? Theme.danger : Theme.menuMutedText
                wrapMode: Text.WordWrap
            }

            ShellButton {
                label: "Show all widgets"
                enabled: root.panelSettingsModel.mutationReady && !root.panelSettingsModel.busy
                onActivated: root.panelSettingsModel.reset()
            }
        }

        PicomSettingsPane { model: root.appearanceModel.picom }

        SectionLabel {
            visible: root.additionalCapabilities.length > 0
            label: "Additional capabilities"
        }

        Repeater {
            model: root.additionalCapabilities
            delegate: StatusCard {
                id: capabilityCard
                required property var modelData
                label: capabilityCard.modelData.label
                statusState: capabilityCard.modelData.status
                value: capabilityCard.modelData.status
                detail: capabilityCard.modelData.detail
            }
        }

        SectionLabel {
            visible: root.appearanceModel.errors.length > 0
            label: "Unresolved details"
        }

        Repeater {
            model: root.appearanceModel.errors
            delegate: StatusCard {
                id: errorCard
                required property var modelData
                label: root.displayName(errorCard.modelData.scope)
                statusState: "failed"
                value: errorCard.modelData.code
                detail: errorCard.modelData.detail
            }
        }

    }
}
