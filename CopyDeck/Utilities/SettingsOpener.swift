import AppKit
import SwiftUI

extension Notification.Name {
    static let copyDeckOpenSettings = Notification.Name("copyDeckOpenSettings")
}

/// Ponte verso `openSettings` (obbligatorio con la scena SwiftUI `Settings`, non `showSettingsWindow:`).
@MainActor
enum SettingsOpener {
    private static var openAction: OpenSettingsAction?

    static func register(_ action: OpenSettingsAction) {
        openAction = action
    }

    static func open() {
        AppCoordinator.closeAllPanels()
        if let openAction {
            openAction()
        } else {
            NotificationCenter.default.post(name: .copyDeckOpenSettings, object: nil)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            SettingsWindowController.handleSettingsPresented()
        }
    }
}

/// Vista minimale nella `WindowGroup` per `Environment(\.openSettings)`.
struct SettingsOpenerView: View {
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        Color.clear
            .frame(width: 1, height: 1)
            .background(SettingsBridgeWindowHook())
            .onAppear {
                SettingsOpener.register(openSettings)
                SettingsBridgeWindow.hide()
            }
            .onReceive(NotificationCenter.default.publisher(for: .copyDeckOpenSettings)) { _ in
                openSettings()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                    SettingsWindowController.handleSettingsPresented()
                }
            }
    }
}

enum SettingsBridgeWindow {
    static let identifier = "copydeck.settings-bridge"

    static func hide() {
        for window in NSApp.windows where window.identifier?.rawValue == identifier {
            window.orderOut(nil)
        }
    }

    @MainActor
    static func attach(to window: NSWindow) {
        window.identifier = NSUserInterfaceItemIdentifier(identifier)
        window.orderOut(nil)
    }
}

private struct SettingsBridgeWindowHook: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView(frame: .zero)
        DispatchQueue.main.async {
            if let window = view.window {
                SettingsBridgeWindow.attach(to: window)
            }
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}