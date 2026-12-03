import DeckLocalization
import SwiftUI

enum CopyDeckGuideTopic: String, CaseIterable, Identifiable {
    case start, panel, groups, paste, history, privacy, shortcuts

    var id: String { rawValue }

    var title: String {
        switch self {
        case .start: tr("Get started")
        case .panel: tr("Open the panel")
        case .groups: tr("Groups")
        case .paste: tr("Paste and copy")
        case .history: tr("History options")
        case .privacy: tr("Privacy")
        case .shortcuts: tr("Shortcuts and panel")
        }
    }

    var symbol: String {
        switch self {
        case .start: "sparkles"
        case .panel: "menubar.rectangle"
        case .groups: "folder.fill"
        case .paste: "doc.on.clipboard"
        case .history: "clock.arrow.circlepath"
        case .privacy: "hand.raised.fill"
        case .shortcuts: "command"
        }
    }

    var color: Color {
        switch self {
        case .start: .accentColor
        case .panel: .blue
        case .groups: .orange
        case .paste: .green
        case .history: .purple
        case .privacy: .red
        case .shortcuts: .secondary
        }
    }

    var bodyText: String {
        switch self {
        case .start:
            tr("{1} keeps clipboard history in the menu bar. Open Settings from the panel toolbar to tune capture, groups, and shortcuts.", AppIdentity.name)
        case .panel:
            tr("Click the menu bar icon or use the global shortcut from Settings (default {1}).",
               KeyboardShortcut.defaultPanelToggle.displayString)
        case .groups:
            tr("Create colored groups in Settings. ⌘1–⌘9 switch scopes. Star a group to show it as a chip next to the scope menu.")
        case .paste:
            tr("Return or double-click pastes. Context menu offers plain text. With Accessibility enabled, {1} auto-pastes into the previous app.", AppIdentity.name)
        case .history:
            tr("In Settings → History: reorder list after panel actions, remember the selected row, or pin starred items to the top—each is optional and off by default.")
        case .privacy:
            tr("Ignored apps, concealed/transient pasteboard types, and sensitive-content heuristics are described under Settings → Privacy and history.")
        case .shortcuts:
            tr("Click a field and press the new combination (at least ⌘). Esc cancels. Defaults: panel {1}, pause {2}.",
               KeyboardShortcut.defaultPanelToggle.displayString,
               KeyboardShortcut.defaultRecordingToggle.displayString)
        }
    }

    var searchableText: String {
        [title, bodyText].joined(separator: " ")
    }
}