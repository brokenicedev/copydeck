import AppKit
import Foundation

@MainActor
enum AppCoordinator {
    static weak var appState: AppState?
    static weak var historyPanel: HistoryPanelController?
    static weak var statusBar: StatusBarController?
    static var globalHotKeyService: GlobalHotKeyService?

    /// App che aveva il focus prima di aprire il pannello (es. campo di testo).
    static var pasteTargetApp: NSRunningApplication?
    private static var pasteTargetPID: pid_t?

    static func closeAllPanels() {
        historyPanel?.close()
    }

    static func makeGlobalHotKeyBindings() -> [GlobalHotKeyBinding] {
        let panelShortcut = Preferences.panelToggleShortcut
        let recordShortcut = Preferences.recordingToggleShortcut
        return [
            GlobalHotKeyBinding(
                id: 1,
                keyCode: UInt32(panelShortcut.keyCode),
                modifiers: panelShortcut.carbonModifiers,
                handler: {
                    Task { @MainActor in
                        PasteTargetTracker.captureForHotKey()
                        historyPanel?.toggleFromHotKey()
                    }
                }
            ),
            GlobalHotKeyBinding(
                id: 2,
                keyCode: UInt32(recordShortcut.keyCode),
                modifiers: recordShortcut.carbonModifiers,
                handler: {
                    Task { @MainActor in
                        appState?.isRecording.toggle()
                    }
                }
            ),
        ]
    }

    static func reloadGlobalHotKeys() {
        globalHotKeyService?.replaceBindings(makeGlobalHotKeyBindings())
    }

    static func refreshMenuBarIcon() {
        statusBar?.refreshIcon()
    }

    static var pastePanel: HistoryPanelController? { historyPanel }

    static func capturePasteTargetIfNeeded() {
        PasteTargetTracker.captureForPanelOpen()
    }

    static func storePasteTarget(_ app: NSRunningApplication) {
        pasteTargetApp = app
        pasteTargetPID = app.processIdentifier
    }

    /// Risolve l’app target anche se l’istanza `NSRunningApplication` è stata ricreata.
    static func resolvedPasteTarget() -> NSRunningApplication? {
        if let pid = pasteTargetPID,
           let app = NSRunningApplication(processIdentifier: pid),
           !app.isTerminated {
            return app
        }
        if let app = pasteTargetApp, !app.isTerminated {
            return app
        }
        return nil
    }
}
