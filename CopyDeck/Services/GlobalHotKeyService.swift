import Carbon
import Foundation

struct GlobalHotKeyBinding {
    let id: UInt32
    let keyCode: UInt32
    let modifiers: UInt32
    let handler: () -> Void
}

final class GlobalHotKeyService {
    private var hotKeyRefs: [EventHotKeyRef] = []
    private var bindings: [UInt32: () -> Void] = [:]
    private var eventHandlerRef: EventHandlerRef?

    init(bindings: [GlobalHotKeyBinding]) {
        for binding in bindings {
            self.bindings[binding.id] = binding.handler
        }
        register(bindings: bindings)
    }

    convenience init(handler: @escaping () -> Void) {
        self.init(bindings: [
            GlobalHotKeyBinding(
                id: 1,
                keyCode: UInt32(kVK_ANSI_V),
                modifiers: UInt32(cmdKey | shiftKey),
                handler: handler
            ),
        ])
    }

    func replaceBindings(_ bindings: [GlobalHotKeyBinding]) {
        bindings.forEach { self.bindings[$0.id] = $0.handler }
        register(bindings: bindings)
    }

    private func register(bindings: [GlobalHotKeyBinding]) {
        unregister()
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))

        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData -> OSStatus in
                guard let userData else { return OSStatus(eventNotHandledErr) }
                let service = Unmanaged<GlobalHotKeyService>.fromOpaque(userData).takeUnretainedValue()
                var hotID = EventHotKeyID()
                GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hotID
                )
                if let action = service.bindings[hotID.id] {
                    DispatchQueue.main.async { action() }
                    return noErr
                }
                return OSStatus(eventNotHandledErr)
            },
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandlerRef
        )

        for binding in bindings {
            var ref: EventHotKeyRef?
            let signature = OSType(0x43415045) // CAPE
            let hotKeyID = EventHotKeyID(signature: signature, id: binding.id)
            RegisterEventHotKey(
                binding.keyCode,
                binding.modifiers,
                hotKeyID,
                GetApplicationEventTarget(),
                0,
                &ref
            )
            if let ref { hotKeyRefs.append(ref) }
        }
    }

    func unregister() {
        for ref in hotKeyRefs {
            UnregisterEventHotKey(ref)
        }
        hotKeyRefs.removeAll()
        if let eventHandlerRef {
            RemoveEventHandler(eventHandlerRef)
            self.eventHandlerRef = nil
        }
    }

    deinit {
        unregister()
    }
}
