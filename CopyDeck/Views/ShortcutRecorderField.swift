import AppKit
import DeckLocalization
import SwiftUI

struct ShortcutRecorderField: View {
    var title: String
    var detail: String
    @Binding var shortcut: KeyboardShortcut
    @State private var isRecording = false
    @State private var recorder = ShortcutCaptureSession()

    var body: some View {
        SettingsCheckRow(title: title, detail: detail) {
            Button {
                if isRecording {
                    stopRecording(apply: false)
                } else {
                    startRecording()
                }
            } label: {
                Group {
                    if isRecording {
                        Text(tr("Press the combination…"))
                            .foregroundStyle(Color.accentColor)
                    } else {
                        Text(shortcut.displayString)
                            .font(.system(.body, design: .rounded))
                    }
                }
                .frame(minWidth: 120, alignment: .trailing)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.primary.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    private func startRecording() {
        isRecording = true
        recorder.begin { event in
            if event.keyCode == 53 {
                stopRecording(apply: false)
                return
            }
            guard let captured = KeyboardShortcut.from(event: event), captured.isValidGlobalShortcut else { return }
            shortcut = captured
            stopRecording(apply: true)
        }
    }

    private func stopRecording(apply: Bool) {
        _ = apply
        recorder.end()
        isRecording = false
    }
}

@MainActor
final class ShortcutCaptureSession {
    private var monitor: Any?

    func begin(handler: @escaping (NSEvent) -> Void) {
        end()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            handler(event)
            return nil
        }
    }

    func end() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
    }

    deinit {
        if let monitor {
            NSEvent.removeMonitor(monitor)
        }
    }
}