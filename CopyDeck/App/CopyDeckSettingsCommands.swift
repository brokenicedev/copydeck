import DeckLocalization
import SwiftUI

/// Route ⌘, and the app Settings menu item to `SettingsWindowController`, not the empty `Settings` scene.
struct CopyDeckSettingsCommands: Commands {
    var body: some Commands {
        CommandGroup(replacing: .appSettings) {
            Button(tr("Settings…")) {
                SettingsWindowController.show()
            }
            .keyboardShortcut(",", modifiers: .command)
        }
    }
}