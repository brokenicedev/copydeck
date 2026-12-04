import DeckDesign
import DeckLocalization
import SwiftUI

private enum SettingsTab: Hashable {
    case general
    case panel
    case history
    case privacy
    case appearance
}

struct PreferencesView: View {
    @EnvironmentObject private var appState: AppState
    @State private var selectedTab: SettingsTab = .general
    @State private var maxHistory = Preferences.maxHistoryCount
    @State private var launchAtLogin = LaunchAtLogin.isEnabled
    @State private var closeAfterPaste = Preferences.closePanelAfterPaste
    @State private var openInPasswordFields = Preferences.openPanelInPasswordFields
    @State private var generalShortcut = Preferences.generalScopeShortcut
    @State private var panelPosition = Preferences.panelPosition
    @State private var launchAtLoginError: String?
    @State private var accessibilityTrusted = AccessibilityAuthorization.isTrusted
    @State private var autoCheckUpdates = UpdaterController.shared.automaticallyChecksForUpdates
    @State private var skipSensitive = Preferences.skipSensitiveCapture
    @State private var maskSensitive = Preferences.maskSensitiveInList
    @State private var hideFromCapture = Preferences.hidePanelFromScreenCapture
    @State private var showSourceIcons = Preferences.showSourceAppIcons
    @State private var debugPreviewReleaseMenuBarIcon = Preferences.debugPreviewReleaseMenuBarIcon
    @State private var updateHistoryAfterAction = Preferences.updateHistoryAfterPanelAction
    @State private var rememberSelection = Preferences.rememberPanelSelection
    @State private var pinStarredToTop = Preferences.pinStarredItemsToTop
    @State private var panelShortcut = Preferences.panelToggleShortcut
    @State private var recordingShortcut = Preferences.recordingToggleShortcut
    @State private var shortcutConflictMessage: String?
    @State private var showClearAllHistoryConfirm = false
    @State private var showClearListConfirm = false
    @State private var listToClear: HistoryScope = .general

    var body: some View {
        TabView(selection: $selectedTab) {
            PreferencesGeneralTab(
                launchAtLogin: $launchAtLogin,
                launchAtLoginError: $launchAtLoginError,
                panelPosition: $panelPosition,
                autoCheckUpdates: $autoCheckUpdates,
                applyLaunchAtLogin: applyLaunchAtLogin
            )
            .tabItem { Label(tr("General"), systemImage: "gearshape") }
            .tag(SettingsTab.general)

            PreferencesPanelTab(
                closeAfterPaste: $closeAfterPaste,
                openInPasswordFields: $openInPasswordFields,
                accessibilityTrusted: accessibilityTrusted,
                accessibilityFooterSteps: accessibilityFooterSteps,
                panelShortcut: $panelShortcut,
                recordingShortcut: $recordingShortcut,
                generalShortcut: $generalShortcut,
                shortcutConflictMessage: shortcutConflictMessage,
                restoreDefaultShortcuts: restoreDefaultShortcuts
            )
            .tabItem { Label(tr("Panel"), systemImage: "keyboard") }
            .tag(SettingsTab.panel)

            PreferencesHistoryTab(
                maxHistory: $maxHistory,
                updateHistoryAfterAction: $updateHistoryAfterAction,
                rememberSelection: $rememberSelection,
                pinStarredToTop: $pinStarredToTop,
                listToClear: $listToClear,
                showClearListConfirm: $showClearListConfirm,
                showClearAllHistoryConfirm: $showClearAllHistoryConfirm
            )
            .tabItem { Label(tr("History"), systemImage: "clock.arrow.circlepath") }
            .tag(SettingsTab.history)

            PreferencesPrivacyTab(
                skipSensitive: $skipSensitive,
                maskSensitive: $maskSensitive,
                hideFromCapture: $hideFromCapture,
                showSourceIcons: $showSourceIcons
            )
            .tabItem { Label(tr("Privacy"), systemImage: "hand.raised") }
            .tag(SettingsTab.privacy)

            appearanceTab
                .tabItem { Label(tr("Appearance"), systemImage: "paintpalette") }
                .tag(SettingsTab.appearance)
        }
        .frame(width: 680, height: 560)
        .id(appState.language)
        .appThemed()
        .onAppear {
            refreshAccessibilityStatus()
            SettingsWindowController.refreshScreenCapturePrivacy()
        }
        .onReceive(Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()) { _ in
            refreshAccessibilityStatus()
        }
        .onDisappear(perform: save)
        .alert(tr("Clear list?"), isPresented: $showClearListConfirm) {
            Button(tr("Cancel"), role: .cancel) {}
            Button(tr("Clear"), role: .destructive) {
                appState.clearScope(listToClear)
            }
        } message: {
            Text(clearListAlertMessage)
        }
        .alert(tr("Clear all history?"), isPresented: $showClearAllHistoryConfirm) {
            Button(tr("Cancel"), role: .cancel) {}
            Button(tr("Clear all history"), role: .destructive) {
                appState.clearHistory()
            }
        } message: {
            Text(tr("Everything in General and in every group will be deleted permanently."))
        }
    }

    @ViewBuilder
    private var appearanceTab: some View {
        #if DEBUG
        PreferencesAppearanceTab(debugPreviewReleaseMenuBarIcon: $debugPreviewReleaseMenuBarIcon)
        #else
        PreferencesAppearanceTab()
        #endif
    }

    private var clearListAlertMessage: String {
        switch listToClear {
        case .general:
            return tr("All items in General will be deleted.")
        case .group(let id):
            return tr("All items in “{1}” will be deleted. The group is kept.", appState.title(for: .group(id)))
        }
    }

    private var accessibilityFooterSteps: String {
        tr(
            "{1} does not appear in the list by itself (normal for Debug builds). After the button above: in Accessibility press + at the bottom, choose {1}.app in the Finder (highlighted folder) and turn on the toggle. It may be listed as {1} or {1} Debug; the bundle is {2}.",
            AppIdentity.name,
            AppIdentity.bundleIdentifier
        )
    }

    private func refreshAccessibilityStatus() {
        accessibilityTrusted = AccessibilityAuthorization.isTrusted
    }

    private func applyLaunchAtLogin(_ enabled: Bool) {
        launchAtLoginError = nil
        do {
            try LaunchAtLogin.setEnabled(enabled)
        } catch {
            launchAtLoginError = error.localizedDescription
            launchAtLogin = LaunchAtLogin.isEnabled
        }
    }

    private func restoreDefaultShortcuts() {
        shortcutConflictMessage = nil
        Preferences.restoreDefaultShortcuts()
        panelShortcut = .defaultPanelToggle
        recordingShortcut = .defaultRecordingToggle
        generalShortcut = .commandShiftLessThan
        Preferences.setPanelToggleShortcut(panelShortcut)
        Preferences.setRecordingToggleShortcut(recordingShortcut)
        AppCoordinator.reloadGlobalHotKeys()
    }

    private func save() {
        if panelShortcut == recordingShortcut {
            shortcutConflictMessage = tr("Open panel and pause can’t use the same combination.")
            panelShortcut = Preferences.panelToggleShortcut
            recordingShortcut = Preferences.recordingToggleShortcut
            return
        }
        shortcutConflictMessage = nil

        Preferences.setClosePanelAfterPaste(closeAfterPaste)
        Preferences.setOpenPanelInPasswordFields(openInPasswordFields)
        Preferences.setGeneralScopeShortcut(generalShortcut)
        Preferences.setMaxHistoryCount(maxHistory)
        Preferences.setSkipSensitiveCapture(skipSensitive)
        Preferences.setMaskSensitiveInList(maskSensitive)
        Preferences.setHidePanelFromScreenCapture(hideFromCapture)
        Preferences.setShowSourceAppIcons(showSourceIcons)
        #if DEBUG
        Preferences.setDebugPreviewReleaseMenuBarIcon(debugPreviewReleaseMenuBarIcon)
        #endif
        Preferences.setUpdateHistoryAfterPanelAction(updateHistoryAfterAction)
        Preferences.setRememberPanelSelection(rememberSelection)
        Preferences.setPinStarredItemsToTop(pinStarredToTop)
        Preferences.setPanelToggleShortcut(panelShortcut)
        appState.reloadFromStore()
        Preferences.setRecordingToggleShortcut(recordingShortcut)
        AppCoordinator.reloadGlobalHotKeys()
        AppCoordinator.historyPanel?.refreshScreenCapturePrivacy()
        AppCoordinator.historyPanel?.refreshPanelDeactivateBehavior()
        SettingsWindowController.refreshScreenCapturePrivacy()
    }
}

// MARK: - General

private struct PreferencesGeneralTab: View {
    @EnvironmentObject private var appState: AppState
    @Binding var launchAtLogin: Bool
    @Binding var launchAtLoginError: String?
    @Binding var panelPosition: PanelPosition
    @Binding var autoCheckUpdates: Bool
    var applyLaunchAtLogin: (Bool) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                SectionCard(tr("General")) {
                    SettingsCheckRow(title: tr("Language"), detail: tr("Interface language")) {
                        SegmentedPills(selection: $appState.language, options: AppLanguage.allCases, label: \.displayName)
                    }
                    Divider().padding(.leading, 18)
                    SettingsCheckRow(title: tr("Open at login"), detail: tr("Start {1} when you log in", AppIdentity.name)) {
                        Toggle("", isOn: $launchAtLogin)
                            .toggleStyle(.switch)
                            .labelsHidden()
                            .onChange(of: launchAtLogin) { _, enabled in
                                applyLaunchAtLogin(enabled)
                            }
                    }
                    Divider().padding(.leading, 18)
                    SettingsCheckRow(title: tr("Panel position"), detail: tr("Where the floating panel opens")) {
                        Picker("", selection: $panelPosition) {
                            ForEach(PanelPosition.allCases) { position in
                                Text(position.title).tag(position)
                            }
                        }
                        .labelsHidden()
                        .fixedSize()
                        .onChange(of: panelPosition) { _, value in
                            Preferences.setPanelPosition(value)
                        }
                    }
                }
                if let launchAtLoginError {
                    settingsSectionFooter(launchAtLoginError)
                        .foregroundStyle(.red)
                }

                SectionCard(tr("Updates")) {
                    SettingsCheckRow(title: tr("Version"), detail: UpdaterController.currentVersionDescription) {
                        if UpdaterController.shared.isAvailable {
                            Button(tr("Check for Updates…")) {
                                UpdaterController.shared.checkForUpdates()
                            }
                        }
                    }
                    if UpdaterController.shared.isAvailable {
                        Divider().padding(.leading, 18)
                        SettingsCheckRow(
                            title: tr("Check automatically"),
                            detail: tr("Looks for a new version in the background")
                        ) {
                            Toggle("", isOn: $autoCheckUpdates)
                                .toggleStyle(.switch)
                                .labelsHidden()
                                .onChange(of: autoCheckUpdates) { _, enabled in
                                    UpdaterController.shared.automaticallyChecksForUpdates = enabled
                                }
                        }
                    }
                }
                if !UpdaterController.shared.isAvailable {
                    settingsSectionFooter(tr("Automatic updates are disabled in Debug builds."))
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(ThemeBackground())
    }
}

// MARK: - Panel

private struct PreferencesPanelTab: View {
    @Binding var closeAfterPaste: Bool
    @Binding var openInPasswordFields: Bool
    let accessibilityTrusted: Bool
    let accessibilityFooterSteps: String
    @Binding var panelShortcut: KeyboardShortcut
    @Binding var recordingShortcut: KeyboardShortcut
    @Binding var generalShortcut: GeneralScopeShortcut
    let shortcutConflictMessage: String?
    var restoreDefaultShortcuts: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                SectionCard(tr("Shortcuts and panel")) {
                    ShortcutRecorderField(
                        title: tr("Open the panel"),
                        detail: tr("Global shortcut to show the floating panel"),
                        shortcut: $panelShortcut
                    )
                    Divider().padding(.leading, 18)
                    ShortcutRecorderField(
                        title: tr("Pause recording"),
                        detail: tr("Toggle whether copies are saved"),
                        shortcut: $recordingShortcut
                    )
                    Divider().padding(.leading, 18)
                    SettingsCheckRow(title: tr("Back to General"), detail: tr("Shortcut to switch to General scope")) {
                        Picker("", selection: $generalShortcut) {
                            ForEach(GeneralScopeShortcut.allCases) { shortcut in
                                Text(shortcut.title).tag(shortcut)
                            }
                        }
                        .labelsHidden()
                        .fixedSize()
                    }
                    Divider().padding(.leading, 18)
                    HStack {
                        Button(tr("Restore default shortcuts"), action: restoreDefaultShortcuts)
                        Spacer()
                        Button(tr("Reset panel size")) {
                            AppCoordinator.historyPanel?.resetPanelSizeToDefault()
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    if let shortcutConflictMessage {
                        Text(shortcutConflictMessage)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .padding(.horizontal, 18)
                            .padding(.bottom, 8)
                    }
                }
                settingsSectionFooter(
                    tr(
                        "Click a field and press the new combination (at least ⌘). Esc cancels. Defaults: panel {1}, pause {2}. Panel {3}×{4} pt.",
                        KeyboardShortcut.defaultPanelToggle.displayString,
                        KeyboardShortcut.defaultRecordingToggle.displayString,
                        String(Int(HistoryPanelMetrics.width)),
                        String(Int(HistoryPanelMetrics.height))
                    )
                )

                SectionCard(tr("Auto-paste")) {
                    SettingsCheckRow(
                        title: tr("Close the panel after pasting"),
                        detail: tr("Return to the previous app after you paste")
                    ) {
                        Toggle("", isOn: $closeAfterPaste)
                            .toggleStyle(.switch)
                            .labelsHidden()
                            .onChange(of: closeAfterPaste) { _, value in
                                Preferences.setClosePanelAfterPaste(value)
                                AppCoordinator.historyPanel?.refreshPanelDeactivateBehavior()
                            }
                    }
                    Divider().padding(.leading, 18)
                    SettingsCheckRow(
                        title: tr("Also open in password fields"),
                        detail: tr("Allows the panel shortcut in secure password fields")
                    ) {
                        Toggle("", isOn: $openInPasswordFields)
                            .toggleStyle(.switch)
                            .labelsHidden()
                            .onChange(of: openInPasswordFields) { _, value in
                                Preferences.setOpenPanelInPasswordFields(value)
                            }
                    }
                    Divider().padding(.leading, 18)
                    if accessibilityTrusted {
                        SettingsCheckRow(
                            title: tr("Auto-paste is active"),
                            detail: tr("Accessibility is enabled for {1}", AppIdentity.name)
                        ) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 10) {
                            SettingsCheckRow(
                                title: tr("Accessibility permission required"),
                                detail: tr("Needed to paste into the previous app")
                            ) {
                                Image(systemName: "lock.fill")
                                    .foregroundStyle(.secondary)
                            }
                            Button(tr("Add {1} to Accessibility", AppIdentity.name)) {
                                AccessibilityAuthorization.openRegistrationAssistant()
                            }
                            .buttonStyle(.borderedProminent)
                            .padding(.horizontal, 18)
                            .padding(.bottom, 10)
                        }
                    }
                }
                settingsSectionFooter(
                    accessibilityTrusted
                        ? tr("After granting Accessibility permission the first time, quit {1} and open it again once. Auto-paste then stays active. With “Also open in password fields” turned off, the panel shortcut does not work while the focus is in a password field.", AppIdentity.name)
                        : accessibilityFooterSteps
                )
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(ThemeBackground())
    }
}

// MARK: - History

private struct PreferencesHistoryTab: View {
    @EnvironmentObject private var appState: AppState
    @Binding var maxHistory: Int
    @Binding var updateHistoryAfterAction: Bool
    @Binding var rememberSelection: Bool
    @Binding var pinStarredToTop: Bool
    @Binding var listToClear: HistoryScope
    @Binding var showClearListConfirm: Bool
    @Binding var showClearAllHistoryConfirm: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                SectionCard(tr("History")) {
                    SettingsCheckRow(title: tr("Keep up to {1} items", String(maxHistory)), detail: tr("Older items are removed")) {
                        Stepper("", value: $maxHistory, in: 50...10_000, step: 50)
                            .labelsHidden()
                    }
                    Divider().padding(.leading, 18)
                    SettingsCheckRow(
                        title: tr("Move item to top after copy or paste from the panel"),
                        detail: tr("Updates order after you use an item")
                    ) {
                        Toggle("", isOn: $updateHistoryAfterAction).toggleStyle(.switch).labelsHidden()
                    }
                    Divider().padding(.leading, 18)
                    SettingsCheckRow(
                        title: tr("Remember selection when reopening the panel"),
                        detail: tr("Per scope: General and each group")
                    ) {
                        Toggle("", isOn: $rememberSelection).toggleStyle(.switch).labelsHidden()
                    }
                    Divider().padding(.leading, 18)
                    SettingsCheckRow(title: tr("Show starred items at the top"), detail: tr("Within each scope")) {
                        Toggle("", isOn: $pinStarredToTop).toggleStyle(.switch).labelsHidden()
                    }
                }
                settingsSectionFooter(tr("List order defaults to date. The three options above are off by default."))

                GroupsSettingsView()

                SectionCard(tr("Empty lists")) {
                    SettingsCheckRow(title: tr("List to clear"), detail: tr("Scope whose items will be deleted")) {
                        Picker("", selection: $listToClear) {
                            Text(appState.title(for: .general)).tag(HistoryScope.general)
                            ForEach(appState.sortedGroups) { group in
                                Text(group.name).tag(HistoryScope.group(group.id))
                            }
                        }
                        .labelsHidden()
                        .fixedSize()
                    }
                    Divider().padding(.leading, 18)
                    HStack(spacing: 12) {
                        Button(tr("Clear list"), role: .destructive) {
                            showClearListConfirm = true
                        }
                        Button(tr("Clear all history"), role: .destructive) {
                            showClearAllHistoryConfirm = true
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                }
                settingsSectionFooter(
                    tr("“Clear list” removes only the chosen scope. “Clear all history” deletes every item in General and in all groups.")
                )
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(ThemeBackground())
    }
}

// MARK: - Privacy

private struct PreferencesPrivacyTab: View {
    @Binding var skipSensitive: Bool
    @Binding var maskSensitive: Bool
    @Binding var hideFromCapture: Bool
    @Binding var showSourceIcons: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                SectionCard(tr("Privacy and history")) {
                    SettingsCheckRow(title: tr("Don’t save sensitive content"), detail: tr("Skips heuristically detected secrets")) {
                        Toggle("", isOn: $skipSensitive).toggleStyle(.switch).labelsHidden()
                    }
                    Divider().padding(.leading, 18)
                    SettingsCheckRow(title: tr("Mask sensitive content in the list"), detail: tr("Hide previews until you reveal them")) {
                        Toggle("", isOn: $maskSensitive).toggleStyle(.switch).labelsHidden()
                    }
                    Divider().padding(.leading, 18)
                    SettingsCheckRow(title: tr("Hide the panel during screen sharing"), detail: tr("Omits the panel from capture")) {
                        Toggle("", isOn: $hideFromCapture).toggleStyle(.switch).labelsHidden()
                    }
                    Divider().padding(.leading, 18)
                    SettingsCheckRow(title: tr("Show source app icon"), detail: tr("Icon of the app you copied from")) {
                        Toggle("", isOn: $showSourceIcons).toggleStyle(.switch).labelsHidden()
                    }
                }
                settingsSectionFooter(
                    tr("Pasteboard items marked by the system as “concealed” or “transient” are never recorded. Detection of tokens and card numbers is not foolproof.")
                )

                IgnoredAppsSettingsView()
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(ThemeBackground())
    }
}

// MARK: - Appearance

private struct PreferencesAppearanceTab: View {
    #if DEBUG
    @Binding var debugPreviewReleaseMenuBarIcon: Bool
    #endif

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                SectionCard(tr("Theme")) {
                    ThemeSettingsView()
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                }
                settingsSectionFooter(
                    tr("“Sync with OS” only follows macOS light/dark for the selected theme (e.g. CopyDeck / CopyDeck Light), without changing your palette family.")
                )

                #if DEBUG
                SectionCard(tr("Debug")) {
                    SettingsCheckRow(
                        title: tr("Preview release menu bar icon"),
                        detail: tr("Template icon without the debug stripe")
                    ) {
                        Toggle("", isOn: $debugPreviewReleaseMenuBarIcon)
                            .toggleStyle(.switch)
                            .labelsHidden()
                            .onChange(of: debugPreviewReleaseMenuBarIcon) { _, value in
                                Preferences.setDebugPreviewReleaseMenuBarIcon(value)
                                AppCoordinator.refreshMenuBarIcon()
                            }
                    }
                }
                #endif
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(ThemeBackground())
    }
}