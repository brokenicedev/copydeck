import AppKit
import DeckLocalization

@MainActor
enum SettingsWindowController {
    static var isVisible: Bool {
        settingsWindows.contains { $0.isVisible }
    }

    static func show() {
        SettingsOpener.open()
    }

    static func close() {
        for window in settingsWindows where window.isVisible {
            window.orderOut(nil)
        }
        MenuBarAppPolicy.syncAfterWindowChange()
    }

    static func updateTitle() {
        applyScreenCapturePrivacy()
    }

    static func refreshScreenCapturePrivacy() {
        applyScreenCapturePrivacy()
    }

    static func handleSettingsPresented() {
        applyScreenCapturePrivacy()
        installDockPolicyObserversOnSettingsWindows()
        for window in settingsWindows where window.isVisible {
            window.makeKeyAndOrderFront(nil)
        }
    }

    static func isManagedSettingsWindow(_ window: NSWindow) -> Bool {
        isSettingsWindow(window)
    }

    private static var dockPolicyObservers = Set<ObjectIdentifier>()
    private static var settingsCloseObservers: [ObjectIdentifier: NSObjectProtocol] = [:]

    private static var settingsWindows: [NSWindow] {
        NSApp.windows.filter(isSettingsWindow)
    }

    private static func installDockPolicyObserversOnSettingsWindows() {
        for window in settingsWindows {
            let key = ObjectIdentifier(window)
            guard !dockPolicyObservers.contains(key) else { continue }
            dockPolicyObservers.insert(key)
            settingsCloseObservers[key] = NotificationCenter.default.addObserver(
                forName: NSWindow.willCloseNotification,
                object: window,
                queue: .main
            ) { _ in
                Task { @MainActor in
                    MenuBarAppPolicy.scheduleReapply()
                }
            }
        }
    }

    private static func isSettingsWindow(_ window: NSWindow) -> Bool {
        let id = window.identifier?.rawValue ?? ""
        if id == SettingsBridgeWindow.identifier { return false }
        if id.localizedCaseInsensitiveContains("settings") { return true }
        let localized = tr("{1} Settings", BuildFlavor.menuBarAccessibilityLabel)
        if window.title == localized { return true }
        if window.title.localizedCaseInsensitiveContains("settings")
            || window.title.localizedCaseInsensitiveContains("impostazioni") {
            return window.styleMask.contains(.titled) && window.canBecomeMain
        }
        return false
    }

    private static func applyScreenCapturePrivacy() {
        let sharing: NSWindow.SharingType = Preferences.hidePanelFromScreenCapture ? .none : .readOnly
        for window in settingsWindows {
            window.sharingType = sharing
        }
    }
}