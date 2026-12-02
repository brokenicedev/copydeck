import Foundation

enum AppIdentity {
    static let name = "CopyDeck"
    static let bundleIdentifier = "brokenice.it.copydeck"
    /// Bundle ID precedenti, dal più recente: le preferenze vengono copiate da qui al primo avvio.
    static let legacyBundleIdentifiers = ["brokenice.it.cap", "com.francesco.CAP", "com.francesco.CopyAndPaste"]
    static let supportDirectoryName = "CopyDeck"
    /// Cartelle Application Support dei nomi app precedenti, dalla più recente (CAP, poi CopyAndPaste).
    static let legacySupportDirectoryNames = ["CAP", "CopyAndPaste"]
}
