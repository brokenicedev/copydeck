import AppKit
import DeckDesign
import SwiftUI

@main
struct CopyDeckApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var appState = AppState()

    var body: some Scene {
        Settings {
            EmptyView()
        }
        .commands {
            CopyDeckSettingsCommands()
            CopyDeckHelpCommands()
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var hotKeyService: GlobalHotKeyService?
    private var statusBarController: StatusBarController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        Preferences.migrateFromLegacyBundleIfNeeded()
        dismissStrayGuideWindows()
        Task { @MainActor [weak self] in
            self?.wireServices()
        }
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
