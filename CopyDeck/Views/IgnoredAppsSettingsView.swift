import AppKit
import DeckDesign
import DeckLocalization
import SwiftUI

private let previewAppLimit = 3

struct IgnoredAppsSettingsView: View {
    @EnvironmentObject private var appState: AppState
    @State private var bundleIDs: [String] = []
    @State private var showPurgeConfirm = false
    @State private var purgeBundleID: String?
    @State private var showFullList = false

    private var ignored: Set<String> { Preferences.ignoredBundleIDs }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionCard(tr("Ignored apps")) {
                if bundleIDs.isEmpty {
                    Text(tr("No apps in history yet. Copy something from Chrome, Safari, etc."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                } else {
                    let ignoredOnList = bundleIDs.filter { ignored.contains($0) }
                    if !ignoredOnList.isEmpty {
                        Text(tr("{1} ignored", String(ignoredOnList.count)))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 18)
                            .padding(.top, 8)
                    }

                    ForEach(bundleIDs.prefix(previewAppLimit), id: \.self) { bundleID in
                        IgnoredAppRow(
                            bundleID: bundleID,
                            compact: true,
                            isIgnored: ignored.contains(bundleID),
                            onToggle: { enabled in toggle(bundleID, ignored: enabled) },
                            onPurge: { promptPurge(bundleID) }
                        )
                        if bundleID != bundleIDs.prefix(previewAppLimit).last {
                            Divider().padding(.leading, 18)
                        }
                    }

                    if bundleIDs.count > previewAppLimit {
                        Divider().padding(.leading, 18)
                        Button(tr("Manage all apps ({1})…", String(bundleIDs.count))) {
                            showFullList = true
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 8)
                    }
                }

                Divider().padding(.leading, 18)
                Button(tr("Add running app…")) {
                    pickRunningApp()
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
            }
            settingsSectionFooter(
                tr("{1} won’t record copies made while that app is in front. You can also delete items already saved.", AppIdentity.name)
            )
        }
        .onAppear { reloadBundleIDs() }
        .sheet(isPresented: $showFullList) {
            IgnoredAppsFullListView(
                bundleIDs: bundleIDs,
                onToggle: toggle,
                onPurge: promptPurge,
                onAddRunning: pickRunningApp
            )
            .environmentObject(appState)
        }
        .alert(tr("Delete this app’s items?"), isPresented: $showPurgeConfirm) {
            Button(tr("Cancel"), role: .cancel) { purgeBundleID = nil }
            Button(tr("Delete"), role: .destructive) {
                if let id = purgeBundleID {
                    try? appState.deleteClippings(fromBundleID: id)
                    reloadBundleIDs()
                }
                purgeBundleID = nil
            }
        } message: {
            if let id = purgeBundleID {
                Text(tr("Removes from history every item copied from {1}.", SourceApplication.localizedName(forBundleID: id)))
            }
        }
    }

    private func reloadBundleIDs() {
        bundleIDs = (try? appState.store.fetchDistinctSourceBundleIDs()) ?? []
        let runningExtras = NSWorkspace.shared.runningApplications
            .compactMap(\.bundleIdentifier)
            .filter { !bundleIDs.contains($0) }
        bundleIDs.append(contentsOf: runningExtras.filter { bundleID in
            bundleID != AppIdentity.bundleIdentifier
        })
        bundleIDs = Array(Set(bundleIDs)).sorted {
            SourceApplication.localizedName(forBundleID: $0).localizedCompare(
                SourceApplication.localizedName(forBundleID: $1)
            ) == .orderedAscending
        }
    }

    private func toggle(_ bundleID: String, ignored: Bool) {
        var ids = Array(Preferences.ignoredBundleIDs)
        if ignored {
            if !ids.contains(bundleID) { ids.append(bundleID) }
        } else {
            ids.removeAll { $0 == bundleID }
        }
        Preferences.setIgnoredBundleIDs(ids)
    }

    private func promptPurge(_ bundleID: String) {
        purgeBundleID = bundleID
        showPurgeConfirm = true
    }

    private func pickRunningApp() {
        let apps = NSWorkspace.shared.runningApplications
            .filter { app in
                guard let id = app.bundleIdentifier else { return false }
                return id != AppIdentity.bundleIdentifier && app.activationPolicy == .regular
            }
            .sorted { ($0.localizedName ?? "") < ($1.localizedName ?? "") }

        guard !apps.isEmpty else { return }

        let alert = NSAlert()
        alert.messageText = tr("Choose an app")
        alert.informativeText = tr("Select the app to ignore (from the running apps).")
        let popup = NSPopUpButton(frame: NSRect(x: 0, y: 0, width: 280, height: 26))
        popup.addItem(withTitle: "—")
        for app in apps {
            guard let bundleID = app.bundleIdentifier else { continue }
            popup.addItem(withTitle: app.localizedName ?? bundleID)
            popup.lastItem?.representedObject = bundleID
        }
        alert.accessoryView = popup
        alert.addButton(withTitle: tr("Ignore"))
        alert.addButton(withTitle: tr("Cancel"))
        guard alert.runModal() == .alertFirstButtonReturn,
              let selected = popup.selectedItem?.representedObject as? String else { return }
        toggle(selected, ignored: true)
        if !bundleIDs.contains(selected) {
            bundleIDs.append(selected)
            bundleIDs.sort {
                SourceApplication.localizedName(forBundleID: $0).localizedCompare(
                    SourceApplication.localizedName(forBundleID: $1)
                ) == .orderedAscending
            }
        }
    }
}

// MARK: - Full list sheet

private struct IgnoredAppsFullListView: View {
    @Environment(\.dismiss) private var dismiss
    let bundleIDs: [String]
    let onToggle: (String, Bool) -> Void
    let onPurge: (String) -> Void
    let onAddRunning: () -> Void

    private var ignored: Set<String> { Preferences.ignoredBundleIDs }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(bundleIDs, id: \.self) { bundleID in
                        IgnoredAppRow(
                            bundleID: bundleID,
                            compact: false,
                            isIgnored: ignored.contains(bundleID),
                            onToggle: { enabled in onToggle(bundleID, enabled) },
                            onPurge: { onPurge(bundleID) }
                        )
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
                        Divider()
                            .padding(.leading, 52)
                    }
                }
            }
            .navigationTitle(tr("Ignored apps"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(tr("Add running app…")) {
                        dismiss()
                        DispatchQueue.main.async(execute: onAddRunning)
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(tr("Done")) { dismiss() }
                }
            }
        }
        .frame(minWidth: 420, minHeight: 360, idealHeight: 520)
    }
}

// MARK: - Row

private struct IgnoredAppRow: View {
    let bundleID: String
    var compact: Bool
    let isIgnored: Bool
    let onToggle: (Bool) -> Void
    let onPurge: () -> Void

    var body: some View {
        HStack(spacing: compact ? 8 : 10) {
            SourceAppIconView(bundleID: bundleID)
            VStack(alignment: .leading, spacing: compact ? 0 : 2) {
                Text(SourceApplication.localizedName(forBundleID: bundleID))
                    .font(compact ? .subheadline : .body)
                    .lineLimit(1)
                if !compact {
                    Text(bundleID)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 4)
            Toggle("", isOn: Binding(get: { isIgnored }, set: { onToggle($0) }))
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.mini)
            if !compact {
                Button(role: .destructive) {
                    onPurge()
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.plain)
                .help(tr("Delete items already saved from this app"))
            }
        }
        .contextMenu {
            Button(tr("Delete items already saved from this app"), role: .destructive) {
                onPurge()
            }
        }
    }
}