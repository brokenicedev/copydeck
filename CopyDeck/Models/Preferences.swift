import DeckLocalization
import Foundation

enum Preferences {
    private static let defaults = UserDefaults.standard

    static var maxHistoryCount: Int {
        let value = defaults.integer(forKey: Keys.maxHistory)
        return value > 0 ? value : 500
    }

    static func setMaxHistoryCount(_ value: Int) {
        defaults.set(max(50, min(10_000, value)), forKey: Keys.maxHistory)
    }

    static var ignoredBundleIDs: Set<String> {
        Set(defaults.stringArray(forKey: Keys.ignoredApps) ?? [])
    }

    static func setIgnoredBundleIDs(_ ids: [String]) {
        defaults.set(ids, forKey: Keys.ignoredApps)
    }

    /// Chiude il pannello dopo incolla (click o Invio). Default: attivo.
    static var closePanelAfterPaste: Bool {
        if defaults.object(forKey: Keys.closeAfterPaste) == nil { return true }
        return defaults.bool(forKey: Keys.closeAfterPaste)
    }

    static func setClosePanelAfterPaste(_ value: Bool) {
        defaults.set(value, forKey: Keys.closeAfterPaste)
    }

    /// Se attivo, ⌘⇧V / icona aprono il pannello anche con focus su un campo password.
    /// Default: disattivo (macOS Secure Input / campi password bloccano l’apertura).
    static var openPanelInPasswordFields: Bool {
        defaults.bool(forKey: Keys.openPanelInPasswordFields)
    }

    static func setOpenPanelInPasswordFields(_ value: Bool) {
        defaults.set(value, forKey: Keys.openPanelInPasswordFields)
    }

    static var generalScopeShortcut: GeneralScopeShortcut {
        guard let raw = defaults.string(forKey: Keys.generalScopeShortcut),
              let value = GeneralScopeShortcut(rawValue: raw) else {
            return .commandShiftLessThan
        }
        return value
    }

    static func setGeneralScopeShortcut(_ value: GeneralScopeShortcut) {
        defaults.set(value.rawValue, forKey: Keys.generalScopeShortcut)
    }

    static var panelToggleShortcut: KeyboardShortcut {
        loadShortcut(forKey: Keys.panelToggleShortcut) ?? .defaultPanelToggle
    }

    static func setPanelToggleShortcut(_ value: KeyboardShortcut) {
        saveShortcut(value, forKey: Keys.panelToggleShortcut)
    }

    static var recordingToggleShortcut: KeyboardShortcut {
        loadShortcut(forKey: Keys.recordingToggleShortcut) ?? .defaultRecordingToggle
    }

    static func setRecordingToggleShortcut(_ value: KeyboardShortcut) {
        saveShortcut(value, forKey: Keys.recordingToggleShortcut)
    }

    static func restoreDefaultShortcuts() {
        defaults.removeObject(forKey: Keys.panelToggleShortcut)
        defaults.removeObject(forKey: Keys.recordingToggleShortcut)
        setGeneralScopeShortcut(.commandShiftLessThan)
    }

    private static func loadShortcut(forKey key: String) -> KeyboardShortcut? {
        guard let data = defaults.data(forKey: key),
              let shortcut = try? JSONDecoder().decode(KeyboardShortcut.self, from: data) else {
            return nil
        }
        return shortcut.isValidGlobalShortcut ? shortcut : nil
    }

    private static func saveShortcut(_ shortcut: KeyboardShortcut, forKey key: String) {
        guard let data = try? JSONEncoder().encode(shortcut) else { return }
        defaults.set(data, forKey: key)
    }

    /// Dove aprire il pannello quando si usa la scorciatoia da tastiera.
    static var language: AppLanguage {
        AppLanguage(rawValue: defaults.string(forKey: Keys.language) ?? "") ?? .english
    }

    static func setLanguage(_ value: AppLanguage) {
        defaults.set(value.rawValue, forKey: Keys.language)
    }

    static var panelPosition: PanelPosition {
        guard let raw = defaults.string(forKey: Keys.panelPosition),
              let value = PanelPosition(rawValue: raw) else {
            return .followMouse
        }
        return value
    }

    static func setPanelPosition(_ value: PanelPosition) {
        defaults.set(value.rawValue, forKey: Keys.panelPosition)
    }

    /// Pannello fissato: non si chiude quando perde il focus.
    static var isPanelPinned: Bool {
        defaults.bool(forKey: Keys.panelPinned)
    }

    static func setPanelPinned(_ value: Bool) {
        defaults.set(value, forKey: Keys.panelPinned)
    }

    /// Gruppi marcati con la stellina (mostrati accanto alla select).
    static var favoriteGroupIDs: [UUID] {
        (defaults.stringArray(forKey: Keys.favoriteGroupIDs) ?? []).compactMap(UUID.init(uuidString:))
    }

    static func setFavoriteGroupIDs(_ ids: [UUID]) {
        defaults.set(ids.map(\.uuidString), forKey: Keys.favoriteGroupIDs)
    }

    static var skipSensitiveCapture: Bool {
        if defaults.object(forKey: Keys.skipSensitiveCapture) == nil { return true }
        return defaults.bool(forKey: Keys.skipSensitiveCapture)
    }

    static func setSkipSensitiveCapture(_ value: Bool) {
        defaults.set(value, forKey: Keys.skipSensitiveCapture)
    }

    static var maskSensitiveInList: Bool {
        if defaults.object(forKey: Keys.maskSensitiveInList) == nil { return true }
        return defaults.bool(forKey: Keys.maskSensitiveInList)
    }

    static func setMaskSensitiveInList(_ value: Bool) {
        defaults.set(value, forKey: Keys.maskSensitiveInList)
    }

    static var hidePanelFromScreenCapture: Bool {
        if defaults.object(forKey: Keys.hidePanelFromScreenCapture) == nil { return true }
        return defaults.bool(forKey: Keys.hidePanelFromScreenCapture)
    }

    static func setHidePanelFromScreenCapture(_ value: Bool) {
        defaults.set(value, forKey: Keys.hidePanelFromScreenCapture)
    }

    /// Solo utile in build Debug: icona menu bar come in Release (template, senza striscia gialla).
    /// Default attivo finché non salvi esplicitamente `false` in Impostazioni.
    static var debugPreviewReleaseMenuBarIcon: Bool {
        guard BuildFlavor.isDebug else { return false }
        if defaults.object(forKey: Keys.debugPreviewReleaseMenuBarIcon) == nil { return true }
        return defaults.bool(forKey: Keys.debugPreviewReleaseMenuBarIcon)
    }

    static func setDebugPreviewReleaseMenuBarIcon(_ value: Bool) {
        defaults.set(value, forKey: Keys.debugPreviewReleaseMenuBarIcon)
    }

    static var showSourceAppIcons: Bool {
        if defaults.object(forKey: Keys.showSourceAppIcons) == nil { return true }
        return defaults.bool(forKey: Keys.showSourceAppIcons)
    }

    static func setShowSourceAppIcons(_ value: Bool) {
        defaults.set(value, forKey: Keys.showSourceAppIcons)
    }

    /// After copy/paste from the panel, move the item to the top of the list (updates `created_at`). Default: off.
    static var updateHistoryAfterPanelAction: Bool {
        defaults.bool(forKey: Keys.updateHistoryAfterPanelAction)
    }

    static func setUpdateHistoryAfterPanelAction(_ value: Bool) {
        defaults.set(value, forKey: Keys.updateHistoryAfterPanelAction)
    }

    /// Reopen the panel with the last selected row (per scope). Default: off.
    static var rememberPanelSelection: Bool {
        defaults.bool(forKey: Keys.rememberPanelSelection)
    }

    static func setRememberPanelSelection(_ value: Bool) {
        defaults.set(value, forKey: Keys.rememberPanelSelection)
    }

    /// Starred items sort above others in the list. Default: off (date only).
    static var pinStarredItemsToTop: Bool {
        defaults.bool(forKey: Keys.pinStarredItemsToTop)
    }

    static func setPinStarredItemsToTop(_ value: Bool) {
        defaults.set(value, forKey: Keys.pinStarredItemsToTop)
    }

    static func lastSelectedClippingID(for scope: HistoryScope) -> UUID? {
        let key = Keys.lastSelectionPrefix + scope.id
        guard let raw = defaults.string(forKey: key) else { return nil }
        return UUID(uuidString: raw)
    }

    static func setLastSelectedClippingID(_ id: UUID?, for scope: HistoryScope) {
        let key = Keys.lastSelectionPrefix + scope.id
        if let id {
            defaults.set(id.uuidString, forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
    }

    static var unmaskedClippingIDs: Set<UUID> {
        Set((defaults.stringArray(forKey: Keys.unmaskedClippingIDs) ?? []).compactMap(UUID.init(uuidString:)))
    }

    static func setUnmaskedClippingIDs(_ ids: Set<UUID>) {
        defaults.set(ids.map(\.uuidString), forKey: Keys.unmaskedClippingIDs)
    }

    static func markClippingUnmasked(_ id: UUID, unmasked: Bool) {
        var ids = unmaskedClippingIDs
        if unmasked {
            ids.insert(id)
        } else {
            ids.remove(id)
        }
        setUnmaskedClippingIDs(ids)
    }

    static func favoriteListName(slot: Int) -> String {
        let key = Keys.favoriteNamePrefix + String(slot)
        if let custom = defaults.string(forKey: key), !custom.isEmpty {
            return custom
        }
        return tr("Favorites {1}", String(slot))
    }

    static func setFavoriteListName(slot: Int, name: String) {
        defaults.set(name, forKey: Keys.favoriteNamePrefix + String(slot))
    }

    /// Copia le preferenze dai bundle precedenti (vedi `AppIdentity.legacyBundleIdentifiers`), una tantum.
    /// Dal bundle CAP (`brokenice.it.cap`) si copia tutto; dai bundle più vecchi solo le chiavi note allora.
    static func migrateFromLegacyBundleIfNeeded() {
        guard !defaults.bool(forKey: Keys.legacyPreferencesMigrated) else { return }
        defaults.set(true, forKey: Keys.legacyPreferencesMigrated)

        for (index, bundleID) in AppIdentity.legacyBundleIdentifiers.enumerated() {
            guard let legacy = defaults.persistentDomain(forName: bundleID)
                ?? legacyPlist(bundleID: bundleID) else { continue }
            let keys = index == 0
                ? legacy.keys.filter { $0 != Keys.legacyPreferencesMigrated }
                : legacyPreferenceKeys
            for key in keys where defaults.object(forKey: key) == nil {
                if let value = legacy[key] {
                    defaults.set(value, forKey: key)
                }
            }
        }
    }

    private static func legacyPlist(bundleID: String) -> [String: Any]? {
        let plist = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first!
            .appendingPathComponent("Preferences/\(bundleID).plist")
        return NSDictionary(contentsOf: plist) as? [String: Any]
    }

    private static let legacyPreferenceKeys: [String] = {
        var keys = [
            Keys.maxHistory,
            Keys.ignoredApps,
            Keys.closeAfterPaste,
            Keys.openPanelInPasswordFields,
            Keys.generalScopeShortcut,
        ]
        for slot in 1 ... 9 {
            keys.append(Keys.favoriteNamePrefix + String(slot))
        }
        return keys
    }()

    private enum Keys {
        static let maxHistory = "maxHistoryCount"
        static let ignoredApps = "ignoredBundleIDs"
        static let favoriteNamePrefix = "favoriteListName_"
        static let closeAfterPaste = "closePanelAfterPaste"
        static let openPanelInPasswordFields = "openPanelInPasswordFields"
        static let generalScopeShortcut = "generalScopeShortcut"
        static let favoriteGroupIDs = "favoriteGroupIDs"
        static let panelPosition = "panelPosition"
        static let language = "language"
        static let panelPinned = "panelPinned"
        static let legacyPreferencesMigrated = "migratedUserDefaultsFromLegacyBundle"
        static let skipSensitiveCapture = "skipSensitiveCapture"
        static let maskSensitiveInList = "maskSensitiveInList"
        static let hidePanelFromScreenCapture = "hidePanelFromScreenCapture"
        static let showSourceAppIcons = "showSourceAppIcons"
        static let unmaskedClippingIDs = "unmaskedClippingIDs"
        static let panelToggleShortcut = "panelToggleShortcut"
        static let recordingToggleShortcut = "recordingToggleShortcut"
        static let updateHistoryAfterPanelAction = "updateHistoryAfterPanelAction"
        static let rememberPanelSelection = "rememberPanelSelection"
        static let pinStarredItemsToTop = "pinStarredItemsToTop"
        static let lastSelectionPrefix = "lastPanelSelection_"
        static let debugPreviewReleaseMenuBarIcon = "debugPreviewReleaseMenuBarIcon"
    }
}

enum PanelPosition: String, CaseIterable, Identifiable {
    case followMouse
    case belowStatusBarIcon

    var id: String { rawValue }

    var title: String {
        switch self {
        case .followMouse: return tr("Near the pointer")
        case .belowStatusBarIcon: return tr("Below the menu bar icon")
        }
    }
}

enum GeneralScopeShortcut: String, CaseIterable, Identifiable {
    case commandShiftLessThan
    case commandZero
    case commandG

    var id: String { rawValue }

    var title: String {
        switch self {
        case .commandShiftLessThan: return tr("⌘⇧,  (< key)")
        case .commandZero: return "⌘0"
        case .commandG: return "⌘G"
        }
    }
}
