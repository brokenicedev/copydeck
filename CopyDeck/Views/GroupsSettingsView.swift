import DeckDesign
import DeckLocalization
import SwiftUI

struct GroupsSettingsView: View {
    @EnvironmentObject private var appState: AppState
    @State private var draftName = ""
    @State private var draftColorIndex = 0
    @State private var errorMessage: String?
    @State private var successMessage: String?

    private let colorChoices = ClipboardGroup.defaultPalette

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionCard(tr("Groups")) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(tr("Create a group"))
                        .font(.callout.weight(.semibold))
                        .padding(.horizontal, 18)
                        .padding(.top, 10)

                    TextField(tr("Name (e.g. Work, Code…)"), text: $draftName)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit { addGroup() }
                        .padding(.horizontal, 18)

                    HStack(spacing: 8) {
                        Text(tr("Color"))
                            .foregroundStyle(.secondary)
                        ForEach(colorChoices.indices, id: \.self) { index in
                            let hex = colorChoices[index]
                            Circle()
                                .fill(Color(hex: hex) ?? .accentColor)
                                .frame(width: 22, height: 22)
                                .overlay(
                                    Circle()
                                        .strokeBorder(
                                            draftColorIndex == index ? Color.primary : Color.clear,
                                            lineWidth: 2
                                        )
                                )
                                .onTapGesture { draftColorIndex = index }
                        }
                    }
                    .padding(.horizontal, 18)

                    Button(tr("Create group")) {
                        addGroup()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(draftName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .padding(.horizontal, 18)

                    if let successMessage {
                        Text(successMessage)
                            .font(.caption)
                            .foregroundStyle(.green)
                            .padding(.horizontal, 18)
                    }
                    if let errorMessage {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .padding(.horizontal, 18)
                    }

                    if !appState.sortedGroups.isEmpty {
                        Divider().padding(.leading, 18)
                        List {
                            ForEach(appState.sortedGroups) { group in
                                GroupEditorRow(group: group)
                            }
                            .onDelete(perform: deleteGroups)
                            .onMove(perform: moveGroups)
                        }
                        .listStyle(.plain)
                        .frame(minHeight: CGFloat(appState.sortedGroups.count) * 36 + 8)
                        .padding(.horizontal, 12)
                    }
                }
                .padding(.bottom, 8)
            }
            settingsSectionFooter(
                tr("Top to bottom order = ⌘1, ⌘2, … (max 9). Drag to reorder; delete with a swipe or the Delete key.")
            )
        }
    }

    private func addGroup() {
        errorMessage = nil
        successMessage = nil
        let name = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        let hex = colorChoices[draftColorIndex]
        do {
            _ = try appState.addGroup(name: name, colorHex: hex)
            draftName = ""
            successMessage = tr("Group “{1}” created.", name)
        } catch {
            errorMessage = tr("Error: {1}", error.localizedDescription)
        }
    }

    private func moveGroups(from source: IndexSet, to destination: Int) {
        var ordered = appState.sortedGroups
        ordered.move(fromOffsets: source, toOffset: destination)
        try? appState.reorderGroups(ordered)
    }

    private func deleteGroups(at offsets: IndexSet) {
        let ordered = appState.sortedGroups
        for index in offsets {
            try? appState.deleteGroup(id: ordered[index].id)
        }
        if case .group(let id) = appState.activeScope,
           offsets.contains(where: { ordered[$0].id == id }) {
            appState.selectScope(.general)
        }
    }
}

private struct GroupEditorRow: View {
    @EnvironmentObject private var appState: AppState
    let group: ClipboardGroup
    @State private var name: String

    init(group: ClipboardGroup) {
        self.group = group
        _name = State(initialValue: group.name)
    }

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(group.swiftUIColor)
                .frame(width: 12, height: 12)
            TextField(tr("Name"), text: $name)
                .onSubmit { persist() }
            if let label = appState.shortcutLabel(for: .group(group.id)) {
                Text(label)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .onDisappear { persist() }
    }

    private func persist() {
        var updated = group
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.name = trimmed.isEmpty ? group.name : trimmed
        try? appState.updateGroup(updated)
    }
}
