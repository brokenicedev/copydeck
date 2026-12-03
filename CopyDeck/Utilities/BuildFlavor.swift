import Foundation

enum BuildFlavor {
    static var isDebug: Bool {
        #if DEBUG
        true
        #else
        false
        #endif
    }

    static var menuBarAccessibilityLabel: String {
        isDebug ? "\(AppIdentity.name) Debug" : AppIdentity.name
    }

    static var panelTitle: String {
        isDebug ? "\(AppIdentity.name) · Debug" : AppIdentity.name
    }

    /// Striscia gialla e icona non-template solo in Debug, salvo anteprima Release.
    static var menuBarShowsDebugStripe: Bool {
        guard isDebug else { return false }
        if Preferences.debugPreviewReleaseMenuBarIcon { return false }
        if ProcessInfo.processInfo.environment["COPYDECK_MENU_BAR_RELEASE_STYLE"] == "1" { return false }
        return true
    }
}
