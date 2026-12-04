import AppKit

/// CopyDeck è solo menu bar (`LSUIElement`): niente icona nel Dock.
@MainActor
enum MenuBarAppPolicy {
    static func apply() {
        NSApp.setActivationPolicy(.accessory)
    }

    /// macOS può restare `.regular` dopo Impostazioni; ripetiamo il ripristino.
    static func scheduleReapply() {
        apply()
        for delay in [0.05, 0.15, 0.35, 0.6] as [TimeInterval] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                guard !shouldDeferDockHide else { return }
                apply()
            }
        }
    }

    static func syncAfterWindowChange() {
        scheduleReapply()
    }

    /// Non nascondere il Dock mentre impostazioni o guida sono aperte (altrimenti il bottone non apre nulla).
    private static var shouldDeferDockHide: Bool {
        SettingsWindowController.isVisible || GuideWindowController.isVisible
    }
}