import AppKit
import DeckDesign
import DeckLocalization
import SwiftUI

/// Help window for a menu-bar app: no SwiftUI `Window` scene (that would open at launch).
@MainActor
enum GuideWindowController {
    private static var window: NSWindow?

    static var isVisible: Bool {
        window?.isVisible == true
    }

    static func show() {
        AppCoordinator.closeAllPanels()
        guard let appState = AppCoordinator.appState else { return }
        let root = CopyDeckGuideView()
            .environmentObject(appState)
            .frame(
                minWidth: DeckGuide.minimumWidth,
                minHeight: DeckGuide.minimumHeight
            )
        let hosting = NSHostingController(rootView: root)
        if let window {
            window.contentViewController = hosting
        } else {
            let newWindow = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: DeckGuide.defaultWidth, height: DeckGuide.defaultHeight),
                styleMask: [.titled, .closable, .resizable, .fullSizeContentView],
                backing: .buffered,
                defer: false
            )
            newWindow.title = DeckGuide.menuTitle(appName: AppIdentity.name)
            newWindow.titlebarAppearsTransparent = true
            newWindow.titleVisibility = .hidden
            newWindow.contentViewController = hosting
            newWindow.isReleasedWhenClosed = false
            newWindow.center()
            newWindow.identifier = NSUserInterfaceItemIdentifier(DeckGuide.windowID)
            if Preferences.hidePanelFromScreenCapture {
                newWindow.sharingType = .none
            }
            window = newWindow
        }
        if Preferences.hidePanelFromScreenCapture {
            window?.sharingType = .none
        } else {
            window?.sharingType = .readOnly
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    static func close() {
        window?.orderOut(nil)
        MenuBarAppPolicy.syncAfterWindowChange()
    }

    static func updateTitle() {
        window?.title = DeckGuide.menuTitle(appName: AppIdentity.name)
    }
}