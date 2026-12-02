import SwiftUI

struct PreferencesView: View {
    @EnvironmentObject private var appState: AppState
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
    @State private var panelShortcut = Preferences.panelToggleShortcut
    @State private var recordingShortcut = Preferences.recordingToggleShortcut
    @State private var shortcutConflictMessage: String?

    var body: some View {
        Form {
            GroupsSettingsView()

            IgnoredAppsSettingsView()

            Section {
                Toggle(tr("Close the panel after pasting"), isOn: $closeAfterPaste)
                Toggle(tr("Also open in password fields"), isOn: $openInPasswordFields)
                    .onChange(of: openInPasswordFields) { _, value in
                        Preferences.setOpenPanelInPasswordFields(value)
                    }

                if accessibilityTrusted {
                    Label(tr("Auto-paste is active"), systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.secondary)
                } else {
                    Label(tr("Accessibility permission required"), systemImage: "lock.fill")
                        .foregroundStyle(.secondary)

                    Button(tr("Add {1} to Accessibility", AppIdentity.name)) {
                        AccessibilityAuthorization.openRegistrationAssistant()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                }
            } header: {
                Text(tr("Auto-paste"))
            } footer: {
                if accessibilityTrusted {
                    Text(tr("After granting Accessibility permission the first time, quit {1} and open it again once. Auto-paste then stays active. With “Also open in password fields” turned off, the panel shortcut does not work while the focus is in a password field.", AppIdentity.name))
                } else {
                    Text(accessibilityFooterSteps)
                }
            }

            Section {
                Toggle(tr("Don’t save sensitive content"), isOn: $skipSensitive)
                Toggle(tr("Mask sensitive content in the list"), isOn: $maskSensitive)
                Toggle(tr("Hide the panel during screen sharing"), isOn: $hideFromCapture)
                Toggle(tr("Show source app icon"), isOn: $showSourceIcons)
            } header: {
                Text(tr("Privacy and history"))
            } footer: {
                Text(tr("Pasteboard items marked by the system as “concealed” or “transient” are never recorded. Detection of tokens and card numbers is not foolproof."))
                    .font(.caption)
            }

            Section {
                ShortcutRecorderField(label: tr("Open the panel"), shortcut: $panelShortcut)
                ShortcutRecorderField(label: tr("Pause recording"), shortcut: $recordingShortcut)

                Picker(tr("Back to General"), selection: $generalShortcut) {
                    ForEach(GeneralScopeShortcut.allCases) { shortcut in
                        Text(shortcut.title).tag(shortcut)
                    }
                }

                Button(tr("Restore default shortcuts")) {
                    restoreDefaultShortcuts()
                }

                Button(tr("Reset panel size")) {
                    AppCoordinator.historyPanel?.resetPanelSizeToDefault()
                }

                if let shortcutConflictMessage {
                    Text(shortcutConflictMessage)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            } header: {
                Text(tr("Shortcuts and panel"))
            } footer: {
                Text(
                    tr(
                        "Click a field and press the new combination (at least ⌘). Esc cancels. Defaults: panel {1}, pause {2}. Panel {3}×{4} pt.",
                        KeyboardShortcut.defaultPanelToggle.displayString,
                        KeyboardShortcut.defaultRecordingToggle.displayString,
                        String(Int(HistoryPanelMetrics.width)),
                        String(Int(HistoryPanelMetrics.height))
                    )
                )
                .font(.caption)
            }

            Section(tr("General")) {
                Picker(tr("Language"), selection: $appState.language) {
                    ForEach(AppLanguage.allCases) { language in
                        Text(language.displayName).tag(language)
                    }
                }
                Picker(tr("Panel position"), selection: $panelPosition) {
                    ForEach(PanelPosition.allCases) { position in
                        Text(position.title).tag(position)
                    }
                }
                .onChange(of: panelPosition) { _, value in
                    Preferences.setPanelPosition(value)
                }
                Toggle(tr("Open at login"), isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, enabled in
                        applyLaunchAtLogin(enabled)
                    }
                if let launchAtLoginError {
                    Text(launchAtLoginError)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            Section(tr("History")) {
                Stepper(value: $maxHistory, in: 50...10_000, step: 50) {
                    Text(tr("Keep up to {1} items", String(maxHistory)))
                }
                Button(tr("Clear all history"), role: .destructive) {
                    appState.clearHistory()
                }
            }

            Section {
                LabeledContent(tr("Version"), value: UpdaterController.currentVersionDescription)
                if UpdaterController.shared.isAvailable {
                    Toggle(tr("Check automatically"), isOn: $autoCheckUpdates)
                        .onChange(of: autoCheckUpdates) { _, enabled in
                            UpdaterController.shared.automaticallyChecksForUpdates = enabled
                        }
                    Button(tr("Check for Updates…")) {
                        UpdaterController.shared.checkForUpdates()
                    }
                }
            } header: {
                Text(tr("Updates"))
            } footer: {
                if !UpdaterController.shared.isAvailable {
                    Text(tr("Automatic updates are disabled in Debug builds."))
                }
            }
        }
        .formStyle(.grouped)
        .id(appState.language)
        .frame(width: 460, height: 600)
        .onAppear { refreshAccessibilityStatus() }
        .onReceive(Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()) { _ in
            refreshAccessibilityStatus()
        }
        .onDisappear(perform: save)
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
        Preferences.setPanelToggleShortcut(panelShortcut)
        Preferences.setRecordingToggleShortcut(recordingShortcut)
        AppCoordinator.reloadGlobalHotKeys()
        AppCoordinator.historyPanel?.refreshScreenCapturePrivacy()
    }
}
