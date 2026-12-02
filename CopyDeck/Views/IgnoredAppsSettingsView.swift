import AppKit
import SwiftUI

struct IgnoredAppsSettingsView: View {
  @EnvironmentObject private var appState: AppState
  @State private var bundleIDs: [String] = []
  @State private var showPurgeConfirm = false
  @State private var purgeBundleID: String?

  private var ignored: Set<String> { Preferences.ignoredBundleIDs }

  var body: some View {
    Section {
      if bundleIDs.isEmpty {
        Text(tr("No apps in history yet. Copy something from Chrome, Safari, etc."))
          .font(.caption)
          .foregroundStyle(.secondary)
      } else {
        ForEach(bundleIDs, id: \.self) { bundleID in
          IgnoredAppRow(
            bundleID: bundleID,
            isIgnored: ignored.contains(bundleID),
            onToggle: { enabled in toggle(bundleID, ignored: enabled) },
            onPurge: { promptPurge(bundleID) }
          )
        }
      }

      Button(tr("Add running app…")) {
        pickRunningApp()
      }
    } header: {
      Text(tr("Ignored apps"))
    } footer: {
      Text(tr("{1} won’t record copies made while that app is in front. You can also delete items already saved.", AppIdentity.name))
        .font(.caption)
    }
    .onAppear { reloadBundleIDs() }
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

private struct IgnoredAppRow: View {
  let bundleID: String
  let isIgnored: Bool
  let onToggle: (Bool) -> Void
  let onPurge: () -> Void

  var body: some View {
    HStack(spacing: 10) {
      SourceAppIconView(bundleID: bundleID)
      VStack(alignment: .leading, spacing: 2) {
        Text(SourceApplication.localizedName(forBundleID: bundleID))
          .lineLimit(1)
        Text(bundleID)
          .font(.caption2)
          .foregroundStyle(.secondary)
          .lineLimit(1)
      }
      Spacer()
      Toggle("", isOn: Binding(
        get: { isIgnored },
        set: { onToggle($0) }
      ))
      .labelsHidden()
      .toggleStyle(.switch)
      .controlSize(.mini)
      Button(role: .destructive) {
        onPurge()
      } label: {
        Image(systemName: "trash")
      }
      .buttonStyle(.plain)
      .help(tr("Delete items already saved from this app"))
    }
  }
}
