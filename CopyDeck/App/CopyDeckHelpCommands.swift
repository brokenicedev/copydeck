import DeckDesign
import SwiftUI

/// Menu-bar apps should open help via `GuideWindowController`, not a SwiftUI `Window` scene.
struct CopyDeckHelpCommands: Commands {
    var body: some Commands {
        CommandGroup(replacing: .help) {
            Button(DeckGuide.menuTitle(appName: AppIdentity.name)) {
                GuideWindowController.show()
            }
            .keyboardShortcut(DeckGuide.keyboardShortcut)
        }
    }
}