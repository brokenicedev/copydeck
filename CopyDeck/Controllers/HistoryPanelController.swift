import AppKit
import Combine
import SwiftUI

@MainActor
final class HistoryPanelController {
    private let appState: AppState
    private var panel: KeyablePanel?
    private var hostingView: ClipboardPanelHostingView<AnyView>?
    private var keyMonitor: Any?
    private var resignKeyObserver: NSObjectProtocol?
    private var endResizeObserver: NSObjectProtocol?
    private var pinnedObserver: AnyCancellable?
    private var isPerformingPaste = false
    private var openedAt: Date?
    /// Icona nella barra dei menu, usata come ancora quando richiesto dalle impostazioni.
    weak var statusBarButton: NSStatusBarButton?

    init(appState: AppState) {
        self.appState = appState
    }

    var isVisible: Bool {
        panel?.isVisible == true
    }

    func toggleAnchoredToStatusBar(button: NSStatusBarButton) {
        if isVisible {
            close()
            return
        }
        guard !SecureInputProbe.shouldBlockPanelOpen else { return }
        PasteTargetTracker.captureForPanelOpen()
        show(anchor: .statusBar(button), deferFocus: false)
    }

    func toggleFromHotKey() {
        if isVisible {
            close()
            return
        }
        guard !SecureInputProbe.shouldBlockPanelOpen else { return }
        PasteTargetTracker.captureForHotKey()
        NSApp.activate(ignoringOtherApps: true)
        let anchor: PanelAnchor
        if Preferences.panelPosition == .belowStatusBarIcon, let statusBarButton {
            anchor = .statusBar(statusBarButton)
        } else {
            anchor = .cursor
        }
        show(anchor: anchor, deferFocus: true)
        scheduleFocusRetries()
    }

    func refreshPanelDeactivateBehavior() {
        syncHidesOnDeactivate()
    }

    func close() {
        appState.savePanelSelectionForScope()
        syncHidesOnDeactivate()
        panel?.orderOut(nil)
        removeMonitors()
        openedAt = nil
    }

    func refreshScreenCapturePrivacy() {
        guard let panel else { return }
        applyScreenCapturePrivacy(to: panel)
    }

    func applyContentSize(_ size: NSSize) {
        syncPanelMetrics(to: size)
    }

    func resetPanelSizeToDefault() {
        let size = HistoryPanelMetrics.defaultContentSize
        HistoryPanelMetrics.resetSavedContentSize()
        syncPanelMetrics(to: size)
    }

    private func syncPanelMetrics(to size: NSSize) {
        hostingView?.setFrameSize(size)
        panel?.setContentSize(size)
    }

    private enum PanelAnchor {
        case cursor
        case statusBar(NSStatusBarButton)
    }

    private func show(anchor: PanelAnchor, deferFocus: Bool) {
        SettingsWindowController.close()
        let panel = ensurePanel()
        syncPanelMetrics()
        switch anchor {
        case .cursor:
            positionNearMouse(panel)
        case .statusBar(let button):
            positionBelowStatusBar(panel, button: button)
        }
        openedAt = Date()
        appState.prepareForKeyboardNavigation()
        installMonitors()
        syncHidesOnDeactivate()
        panel.makeKeyAndOrderFront(nil)
        if !deferFocus {
            claimKeyboardFocus()
        }
    }

    private func scheduleFocusRetries() {
        let delays: [TimeInterval] = Preferences.openPanelInPasswordFields
            ? [0.03, 0.08, 0.16, 0.28, 0.45]
            : [0.05, 0.12, 0.22, 0.35]
        for delay in delays {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self, self.panel?.isVisible == true else { return }
                self.claimKeyboardFocus()
            }
        }
    }

    private func ensurePanel() -> KeyablePanel {
        if let panel { return panel }
        let root = AnyView(ClipboardPickerView().environmentObject(appState))
        let hosting = ClipboardPanelHostingView(rootView: root)
        hosting.frame = NSRect(origin: .zero, size: HistoryPanelMetrics.contentSize)
        // La dimensione la decide la finestra (ridimensionabile): evita che SwiftUI
        // aggiorni i vincoli della finestra durante il layout (ricorsione di layout).
        hosting.sizingOptions = []
        hosting.autoresizingMask = [.width, .height]
        hosting.appearance = NSAppearance(named: .darkAqua)
        // Invio/frecce gestiti dal local monitor; evita doppia gestione qui.
        hosting.onKeyDown = { _ in false }
        hostingView = hosting

        let panel = KeyablePanel(
            contentRect: hosting.frame,
            styleMask: [.titled, .closable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        panel.title = BuildFlavor.panelTitle
        panel.titlebarAppearsTransparent = true
        panel.titleVisibility = .hidden
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        panel.isReleasedWhenClosed = false
        panel.appearance = NSAppearance(named: .darkAqua)
        panel.backgroundColor = NSColor.windowBackgroundColor
        panel.contentView = hosting
        panel.contentMinSize = HistoryPanelMetrics.minContentSize
        panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
        panel.standardWindowButton(.zoomButton)?.isHidden = true
        applyScreenCapturePrivacy(to: panel)
        self.panel = panel

        resignKeyObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didResignKeyNotification,
            object: panel,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.closeIfResignedOutside() }
        }
        pinnedObserver = appState.$isPanelPinned
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.syncHidesOnDeactivate() }
        syncHidesOnDeactivate()
        endResizeObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didEndLiveResizeNotification,
            object: panel,
            queue: .main
        ) { [weak panel] _ in
            guard let panel else { return }
            let size = panel.contentRect(forFrameRect: panel.frame).size
            Task { @MainActor in HistoryPanelMetrics.saveContentSize(size) }
        }
        return panel
    }

    private func applyScreenCapturePrivacy(to panel: NSPanel) {
        if Preferences.hidePanelFromScreenCapture {
            panel.sharingType = .none
        } else {
            panel.sharingType = .readOnly
        }
    }

    private func syncPanelMetrics() {
        syncPanelMetrics(to: HistoryPanelMetrics.contentSize)
    }

    /// Ripristina il focus sul contenitore SwiftUI (dopo click sulla lista).
    func reclaimPanelKeyboardFocus() {
        claimKeyboardFocus()
    }

    private func claimKeyboardFocus() {
        guard let panel, let hostingView else { return }
        NSApp.activate(ignoringOtherApps: true)
        if panel.isVisible {
            panel.orderFrontRegardless()
            panel.makeKey()
        } else {
            panel.makeKeyAndOrderFront(nil)
        }
        panel.makeFirstResponder(hostingView)
    }

    /// Con “Chiudi dopo l’incolla” spento il pannello non deve sparire quando l’app target va in primo piano.
    private func syncHidesOnDeactivate() {
        guard let panel else { return }
        let keepVisible = appState.isPanelPinned
            || !Preferences.closePanelAfterPaste
            || (Preferences.openPanelInPasswordFields
                && (SecureInputProbe.isSecureEventInputEnabled || SecureInputProbe.isPasswordFieldFocused))
        panel.hidesOnDeactivate = !keepVisible
    }

    private func closeIfResignedOutside() {
        guard !isPerformingPaste, !appState.isPanelPinned, let panel, panel.isVisible else { return }
        let grace: TimeInterval =
            (Preferences.openPanelInPasswordFields
                && (SecureInputProbe.isSecureEventInputEnabled || SecureInputProbe.isPasswordFieldFocused))
            ? 0.75
            : 0.45
        if let openedAt, Date().timeIntervalSince(openedAt) < grace {
            return
        }
        // Non chiudere se il puntatore è ancora sul pannello (es. ⌘⇧V vicino al cursore + Invio).
        let mouse = NSEvent.mouseLocation
        if panel.frame.contains(mouse) {
            return
        }
        close()
    }

    private func positionNearMouse(_ panel: NSPanel) {
        let mouse = NSEvent.mouseLocation
        var origin = NSPoint(x: mouse.x + 12, y: mouse.y - panel.frame.height - 12)
        clampOrigin(&origin, panel: panel, near: mouse)
        panel.setFrameOrigin(origin)
    }

    private func positionBelowStatusBar(_ panel: NSPanel, button: NSStatusBarButton) {
        guard let window = button.window else {
            positionNearMouse(panel)
            return
        }
        let buttonOnScreen = window.convertToScreen(button.convert(button.bounds, to: nil))
        var origin = NSPoint(
            x: buttonOnScreen.midX - panel.frame.width / 2,
            y: buttonOnScreen.minY - panel.frame.height - 4
        )
        clampOrigin(&origin, panel: panel, near: NSPoint(x: buttonOnScreen.midX, y: buttonOnScreen.midY))
        panel.setFrameOrigin(origin)
    }

    private func clampOrigin(_ origin: inout NSPoint, panel: NSPanel, near: NSPoint) {
        if let screen = NSScreen.screens.first(where: { $0.frame.contains(near) }) ?? NSScreen.main {
            let visible = screen.visibleFrame
            origin.x = min(max(origin.x, visible.minX), visible.maxX - panel.frame.width)
            origin.y = min(max(origin.y, visible.minY), visible.maxY - panel.frame.height)
        }
    }

    private func installMonitors() {
        removeMonitors()
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { [weak self] event in
            guard let self else { return event }
            if event.type == .flagsChanged {
                if self.panel?.isVisible == true {
                    self.claimKeyboardFocus()
                }
                return event
            }
            return self.handleKey(event) ? nil : event
        }
    }

    private func removeMonitors() {
        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
            self.keyMonitor = nil
        }
    }

    @discardableResult
    private func handleKey(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)

        if flags.contains(.command) {
            if ScopeKeyboardShortcuts.matchesGeneralShortcut(event) {
                appState.selectScope(.general)
                return true
            }
            if let index = ScopeKeyboardShortcuts.matchesGroupIndexShortcut(event) {
                appState.selectScopeKeyboardIndex(index)
                return true
            }
            return false
        }

        switch event.keyCode {
        case 125:
            appState.selectNextClipping()
            return true
        case 126:
            appState.selectPreviousClipping()
            return true
        case 36, 76:
            if flags.contains(.shift) {
                performPasteSelected(plainTextOnly: true)
            } else {
                performPasteSelected(plainTextOnly: false)
            }
            return true
        case 51, 117:
            appState.deleteSelectedClipping()
            return true
        case 53:
            close()
            return true
        default:
            return false
        }
    }

    private func performPasteSelected(plainTextOnly: Bool) {
        guard let id = appState.selectedClippingID,
              let clipping = appState.filteredClippings.first(where: { $0.id == id }) else { return }
        performPaste(clipping, plainTextOnly: plainTextOnly)
    }

    func performPaste(_ clipping: ClippingRecord, plainTextOnly: Bool = false) {
        guard !isPerformingPaste else { return }
        isPerformingPaste = true
        let refocusPanelAfter = !Preferences.closePanelAfterPaste
        if refocusPanelAfter {
            syncHidesOnDeactivate()
        }
        let finish: () -> Void = { [weak self] in
            guard let self else { return }
            self.isPerformingPaste = false
            if refocusPanelAfter {
                self.claimKeyboardFocus()
            }
        }
        if plainTextOnly {
            PasteService.writePlainToPasteboard(clipping)
            PasteService.deliverToTargetApplication(for: clipping, completion: finish)
        } else {
            PasteService.paste(clipping, completion: finish)
        }
        appState.bumpHistoryAfterPanelUse(clipping.id)
    }
}
