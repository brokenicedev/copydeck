import AppKit
import Carbon.HIToolbox
import CoreGraphics
import DeckLocalization
import UniformTypeIdentifiers

enum PasteService {
    private static var suppressNextCapture = false
    private static var deliverInFlight = false
    private static var lastDeliverStartedAt: Date?
    private static let deliverDebounce: TimeInterval = 0.25

    static func plainText(for record: ClippingRecord) -> String? {
        if let plain = record.plainText, !plain.isEmpty { return plain }
        switch record.payloadFormat {
        case .plainText:
            return String(data: record.payload, encoding: .utf8)
        case .rtf, .html:
            if let attributed = try? NSAttributedString(
                data: record.payload,
                options: [.documentType: record.payloadFormat == .rtf
                    ? NSAttributedString.DocumentType.rtf
                    : NSAttributedString.DocumentType.html],
                documentAttributes: nil
            ) {
                let text = attributed.string.trimmingCharacters(in: .whitespacesAndNewlines)
                if !text.isEmpty { return text }
            }
            return nil
        case .fileURLs:
            return record.plainText ?? FileClipboardSupport.displayLabel(
                for: FileClipboardSupport.existingURLs(from: record.payload)
            )
        case .png, .tiff:
            return record.plainText
        }
    }

    static func writePlainToPasteboard(_ record: ClippingRecord) {
        let pb = NSPasteboard.general
        pb.clearContents()
        guard let text = plainText(for: record) else { return }
        pb.setString(text, forType: .string)
        suppressNextCapture = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            suppressNextCapture = false
        }
    }

    static func writeToPasteboard(_ record: ClippingRecord) {
        let pb = NSPasteboard.general
        pb.clearContents()
        switch record.payloadFormat {
        case .plainText:
            if let text = record.plainText ?? String(data: record.payload, encoding: .utf8) {
                pb.setString(text, forType: .string)
            }
        case .rtf:
            pb.setData(record.payload, forType: .rtf)
            if let text = record.plainText { pb.setString(text, forType: .string) }
        case .html:
            pb.setData(record.payload, forType: .html)
            if let text = record.plainText { pb.setString(text, forType: .string) }
        case .png, .tiff:
            if let image = NSImage(data: record.payload) {
                pb.writeObjects([image])
            } else {
                let type: NSPasteboard.PasteboardType =
                    record.payloadFormat == .tiff ? .tiff : .png
                pb.setData(record.payload, forType: type)
            }
        case .fileURLs:
            let urls = FileClipboardSupport.existingURLs(from: record.payload)
            if !urls.isEmpty {
                pb.writeObjects(urls as [NSURL])
            } else if let text = record.plainText {
                pb.setString(text, forType: .string)
            }
        }
        let suppressDuration: TimeInterval = record.payloadFormat.isImage ? 1.0 : 0.5
        suppressNextCapture = true
        DispatchQueue.main.asyncAfter(deadline: .now() + suppressDuration) {
            suppressNextCapture = false
        }
    }

    @MainActor
    static func paste(_ record: ClippingRecord, completion: (() -> Void)? = nil) {
        guard !deliverInFlight else {
            completion?()
            return
        }
        writeToPasteboard(record)
        deliverToTargetApplication(for: record, completion: completion)
    }

    @MainActor
    static func deliverToTargetApplication(
        for record: ClippingRecord? = nil,
        completion: (() -> Void)? = nil
    ) {
        let now = Date()
        if deliverInFlight {
            completion?()
            return
        }
        if let lastDeliverStartedAt, now.timeIntervalSince(lastDeliverStartedAt) < deliverDebounce {
            completion?()
            return
        }
        lastDeliverStartedAt = now
        deliverInFlight = true

        let target = PasteTargetTracker.resolvedTarget()
        let isImage = record?.payloadFormat.isImage == true
        // Timeout breve: poll finché l’app target è attiva, poi Invio/⌘V senza attesa fissa lunga.
        let activationTimeout: TimeInterval = isImage ? 0.18 : 0.10

        // Pannello fissato: resta visibile, il focus passa comunque all'app target.
        let keepPanelOpen = AppCoordinator.appState?.isPanelPinned == true
        if !keepPanelOpen {
            AppCoordinator.closeAllPanels()
        }

        let finish: () -> Void = {
            deliverInFlight = false
            completion?()
        }

        let sendPaste: () -> Void = {
            switch performPasteIntoTarget() {
            case .success:
                break
            case .missingAccessibility:
                PasteDeliveryNotice.showAccessibilityRequiredOnce()
            case .failed:
                PasteDeliveryNotice.showPasteFailedOnce()
            }
            finish()
        }

        let deliverNow: () -> Void = {
            if !keepPanelOpen { NSApp.hide(nil) }
            sendPaste()
        }

        guard let target else {
            deliverNow()
            return
        }

        target.activate(options: [.activateIgnoringOtherApps, .activateAllWindows])

        if target.isActive {
            // Un giro di run loop: pasteboard + activate devono “settarsi” prima di ⌘V.
            DispatchQueue.main.async(execute: deliverNow)
            return
        }

        let deadline = Date().addingTimeInterval(activationTimeout)
        func pollActivation() {
            if target.isActive || Date() >= deadline {
                if !target.isActive {
                    target.activate(options: [.activateIgnoringOtherApps, .activateAllWindows])
                }
                deliverNow()
                return
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.012) {
                pollActivation()
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.02, execute: pollActivation)
    }

    private enum PasteDeliveryResult {
        case success
        case missingAccessibility
        case failed
    }

    /// Un solo incolla: AX Paste se possibile, altrimenti un ⌘V simulato (mai entrambi).
    @MainActor
    private static func performPasteIntoTarget() -> PasteDeliveryResult {
        guard AccessibilityAuthorization.isTrusted else {
            return .missingAccessibility
        }

        if AccessibilityPaste.pasteIntoFocusedElement() {
            return .success
        }

        simulateCommandV()
        return .success
    }

    private static func simulateCommandV() {
        let keyCode = CGKeyCode(kVK_ANSI_V)
        let source = CGEventSource(stateID: .hidSystemState)
        guard let keyDown = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true),
              let keyUp = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false) else {
            return
        }
        keyDown.flags = .maskCommand
        keyUp.flags = .maskCommand
        keyDown.post(tap: .cgAnnotatedSessionEventTap)
        keyUp.post(tap: .cgAnnotatedSessionEventTap)
    }

    static var shouldSuppressCapture: Bool { suppressNextCapture }
}

@MainActor
enum PasteDeliveryNotice {
    private static var didShowAccessibilityAlert = false
    private static var didShowPasteFailedAlert = false

    static func showAccessibilityRequiredOnce() {
        guard !didShowAccessibilityAlert else { return }
        didShowAccessibilityAlert = true

        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = tr("Enable {1} in Accessibility", AppIdentity.name)
        alert.informativeText = tr("In Accessibility press + and choose this {1}.app (Finder and Settings open now). Then quit and restart {1} once.", AppIdentity.name)
        alert.addButton(withTitle: "OK")
        alert.runModal()
        AccessibilityAuthorization.openRegistrationAssistant()
    }

    static func showPasteFailedOnce() {
        guard !didShowPasteFailedAlert else { return }
        didShowPasteFailedAlert = true

        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = tr("Auto-paste failed")
        alert.informativeText = tr("The content is on the clipboard: you can press ⌘V yourself.")
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
}

private extension PayloadFormat {
    var isImage: Bool {
        switch self {
        case .png, .tiff: return true
        case .fileURLs, .plainText, .rtf, .html: return false
        }
    }
}
