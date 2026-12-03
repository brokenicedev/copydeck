import AppKit
import Combine
import DeckLocalization
import SwiftUI

@MainActor
final class StatusBarController: NSObject {
    private var statusItem: NSStatusItem?
    private let appState: AppState
    private let historyPanel: HistoryPanelController
    private var cancellables = Set<AnyCancellable>()

    init(appState: AppState, historyPanel: HistoryPanelController) {
        self.appState = appState
        self.historyPanel = historyPanel
        super.init()
    }

    func install() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem = item
        guard let button = item.button else { return }
        historyPanel.statusBarButton = button
        button.target = self
        button.action = #selector(handleStatusBarClick(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        updateIcon()
        appState.$isRecording
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.updateIcon() }
            .store(in: &cancellables)
    }

    func refreshIcon() {
        updateIcon()
    }

    private func updateIcon() {
        let image = MenuBarIconFactory.make(
            recording: appState.isRecording,
            debugStripe: BuildFlavor.menuBarShowsDebugStripe
        )
        statusItem?.button?.image = image
        statusItem?.button?.image?.isTemplate = !BuildFlavor.menuBarShowsDebugStripe
        statusItem?.button?.setAccessibilityLabel(BuildFlavor.menuBarAccessibilityLabel)
    }

    @objc private func handleStatusBarClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else { return }
        if event.type == .rightMouseUp {
            showContextMenu(for: sender)
            return
        }
        historyPanel.toggleAnchoredToStatusBar(button: sender)
    }

    private func showContextMenu(for button: NSStatusBarButton) {
        let menu = NSMenu()
        let settings = NSMenuItem(
            title: tr("Settings…"),
            action: #selector(openSettings),
            keyEquivalent: ","
        )
        settings.target = self
        menu.addItem(settings)
        if UpdaterController.shared.isAvailable {
            let updates = NSMenuItem(
                title: tr("Check for Updates…"),
                action: #selector(checkForUpdates),
                keyEquivalent: ""
            )
            updates.target = self
            menu.addItem(updates)
        }
        menu.addItem(.separator())
        let quit = NSMenuItem(
            title: tr("Quit {1}", BuildFlavor.menuBarAccessibilityLabel),
            action: #selector(quitApp),
            keyEquivalent: "q"
        )
        quit.target = self
        menu.addItem(quit)
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height + 4), in: button)
    }

    @objc private func openSettings() {
        SettingsWindowController.show()
    }

    @objc private func checkForUpdates() {
        UpdaterController.shared.checkForUpdates()
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}
