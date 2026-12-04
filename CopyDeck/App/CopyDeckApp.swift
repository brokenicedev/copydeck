import AppKit
import DeckDesign
import SwiftUI

@main
struct CopyDeckApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup(id: "copydeck.settings-bridge") {
            SettingsOpenerView()
                .environmentObject(appState)
        }
        .windowResizability(.contentSize)
        .defaultSize(width: 1, height: 1)

        Settings {
            PreferencesView()
                .environmentObject(appState)
        }
        .commands {
            CopyDeckHelpCommands()
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var hotKeyService: GlobalHotKeyService?
    private var statusBarController: StatusBarController?
    private var windowObservers: [NSObjectProtocol] = []

    func applicationDidBecomeActive(_ notification: Notification) {
        guard !SettingsWindowController.isVisible, !GuideWindowController.isVisible else { return }
        MenuBarAppPolicy.apply()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        MenuBarAppPolicy.apply()
        Preferences.migrateFromLegacyBundleIfNeeded()
        dismissStrayGuideWindows()
        installMenuBarPolicyObservers()
        Task { @MainActor [weak self] in
            self?.wireServices()
            SettingsBridgeWindow.hide()
        }
    }

    private func installMenuBarPolicyObservers() {
        let center = NotificationCenter.default
        windowObservers.append(
            center.addObserver(forName: NSWindow.willCloseNotification, object: nil, queue: .main) { note in
                guard let window = note.object as? NSWindow else { return }
                Task { @MainActor in
                    if SettingsWindowController.isManagedSettingsWindow(window)
                        || window.identifier?.rawValue == DeckGuide.windowID {
                        MenuBarAppPolicy.scheduleReapply()
                    }
                }
            }
        )
        windowObservers.append(
            center.addObserver(forName: NSWindow.didResignKeyNotification, object: nil, queue: .main) { note in
                guard let window = note.object as? NSWindow else { return }
                Task { @MainActor in
                    guard SettingsWindowController.isManagedSettingsWindow(window) else { return }
                    if !SettingsWindowController.isVisible {
                        MenuBarAppPolicy.scheduleReapply()
                    }
                }
            }
        )
    }

    private func dismissStrayGuideWindows() {
        for window in NSApp.windows where window.identifier?.rawValue == DeckGuide.windowID {
            window.orderOut(nil)
        }
    }

    @MainActor
    private func wireServices() {
        guard let appState = AppCoordinator.appState else { return }

        PasteTargetTracker.start()
        UpdaterController.shared.start()

        let historyPanel = HistoryPanelController(appState: appState)
        AppCoordinator.historyPanel = historyPanel

        let statusBar = StatusBarController(appState: appState, historyPanel: historyPanel)
        statusBar.install()
        statusBarController = statusBar
        AppCoordinator.statusBar = statusBar

        let hotKeys = GlobalHotKeyService(bindings: AppCoordinator.makeGlobalHotKeyBindings())
        hotKeyService = hotKeys
        AppCoordinator.globalHotKeyService = hotKeys
    }
}
