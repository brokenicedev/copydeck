import AppKit
import DeckDesign
import DeckLocalization
import SwiftUI

struct ClipboardPickerView: View {
    @EnvironmentObject private var appState: AppState
    @State private var isSearchVisible = false
    @State private var showClearGroupConfirm = false
    @State private var showClearConfirm = false
    @State private var showDeleteItemConfirm = false
    @FocusState private var searchFocused: Bool

    private var scopeBinding: Binding<HistoryScope> {
        Binding(
            get: { appState.activeScope },
            set: { newScope in
                appState.selectScope(newScope)
                if newScope != .general { isSearchVisible = false }
            }
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            Divider().opacity(0.35)
            clippingList
            Divider().opacity(0.35)
            bottomToolbar
        }
        .id(appState.language)
        .frame(
            minWidth: HistoryPanelMetrics.minWidth,
            maxWidth: .infinity,
            minHeight: HistoryPanelMetrics.minHeight,
            maxHeight: .infinity
        )
        .background(ThemeBackground())
        .appThemed()
        .focusable(true)
        .focusEffectDisabled()
        .onKeyPress(.upArrow) {
            appState.selectPreviousClipping()
            return .handled
        }
        .onKeyPress(.downArrow) {
            appState.selectNextClipping()
            return .handled
        }
        .onChange(of: appState.listKeyboardNavigationEpoch) { _, _ in
            searchFocused = false
        }
        .alert(tr("Clear group?"), isPresented: $showClearGroupConfirm) {
            Button(tr("Cancel"), role: .cancel) {}
            Button(tr("Clear"), role: .destructive) {
                appState.clearActiveScope()
            }
        } message: {
            if case .group(let id) = appState.activeScope {
                Text(tr("All items in “{1}” will be deleted. The group is kept.", appState.title(for: .group(id))))
            }
        }
        .alert(tr("Clear General?"), isPresented: $showClearConfirm) {
            Button(tr("Cancel"), role: .cancel) {}
            Button(tr("Clear"), role: .destructive) {
                appState.clearActiveScope()
            }
        } message: {
            Text(tr("All items in General will be deleted."))
        }
        .alert(tr("Delete the selected item?"), isPresented: $showDeleteItemConfirm) {
            Button(tr("Cancel"), role: .cancel) {}
            Button(tr("Delete"), role: .destructive) {
                appState.deleteSelectedClipping()
            }
        }
    }

    private var topBar: some View {
        HStack(alignment: .center, spacing: 8) {
            ScopePickerMenu(selection: scopeBinding)

            if !appState.favoriteGroups.isEmpty {
                FavoriteGroupChips(selection: scopeBinding)
            }

            Spacer(minLength: 0)

            if appState.activeScope == .general {
                HStack(spacing: 6) {
                    if isSearchVisible {
                        TextField(tr("Search"), text: $appState.searchQuery)
                            .textFieldStyle(.plain)
                            .font(.system(size: 12))
                            .focused($searchFocused)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.primary.opacity(0.07))
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                            .frame(width: 196)
                    }

                    HeaderIconButton(
                        systemName: isSearchVisible ? "xmark" : "magnifyingglass",
                        help: isSearchVisible ? tr("Close search") : tr("Search"),
                        isActive: isSearchVisible
                    ) {
                        withAnimation(.easeInOut(duration: 0.12)) {
                            if isSearchVisible {
                                isSearchVisible = false
                                appState.searchQuery = ""
                            } else {
                                isSearchVisible = true
                                searchFocused = true
                            }
                        }
                    }
                }
            }

            HeaderIconButton(
                systemName: appState.isPanelPinned ? "pin.fill" : "pin",
                help: appState.isPanelPinned ? tr("Unpin: close when it loses focus") : tr("Pin: stay open even without focus"),
                isActive: appState.isPanelPinned
            ) {
                appState.isPanelPinned.toggle()
            }

            DeckHelpToolbarButton {
                GuideWindowController.show()
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
    }

    private var bottomToolbar: some View {
        HStack(spacing: 0) {
            PanelToolbarButton(systemName: "gearshape", help: tr("Settings"), isActive: false) {
                SettingsWindowController.show()
            }
            .frame(maxWidth: .infinity)

            PanelToolbarButton(
                systemName: appState.isRecording ? "pause.fill" : "play.fill",
                help: appState.isRecording ? tr("Pause recording") : tr("Resume recording"),
                isActive: appState.isRecording
            ) {
                appState.isRecording.toggle()
            }
            .frame(maxWidth: .infinity)

            PanelToolbarButton(systemName: "trash", help: destructiveToolbarHelp, isActive: false) {
                performDestructiveToolbarAction()
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(Color.black.opacity(0.28))
    }

    private var destructiveToolbarHelp: String {
        if appState.selectedClippingID != nil {
            return tr("Delete item (⌫)")
        }
        switch appState.activeScope {
        case .general: return tr("Clear General")
        case .group: return tr("Clear group")
        }
    }

    private func performDestructiveToolbarAction() {
        if appState.selectedClippingID != nil {
            showDeleteItemConfirm = true
            return
        }
        switch appState.activeScope {
        case .general:
            showClearConfirm = true
        case .group:
            showClearGroupConfirm = true
        }
    }

    @ViewBuilder
    private var clippingList: some View {
        if appState.filteredClippings.isEmpty {
            ContentUnavailableView(emptyTitle, systemImage: "doc.on.clipboard", description: Text(emptySubtitle))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(Array(appState.filteredClippings.enumerated()), id: \.element.id) { index, clipping in
                            ClippingRow(
                                clipping: clipping,
                                index: index + 1,
                                groups: appState.sortedGroups,
                                onAssign: { groupId in appState.moveToGroup(clipping, groupId: groupId) }
                            )
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(rowBackground(for: clipping))
                            .contentShape(Rectangle())
                            .highPriorityGesture(
                                TapGesture(count: 2).onEnded {
                                    appState.paste(clipping)
                                }
                            )
                            .onTapGesture(count: 1) {
                                appState.selectClipping(clipping.id)
                                AppCoordinator.historyPanel?.reclaimPanelKeyboardFocus()
                            }
                            .contextMenu {
                                Button(tr("Paste")) { appState.paste(clipping) }
                                Button(tr("Paste as text")) { appState.paste(clipping, plainTextOnly: true) }
                                Button(tr("Copy")) { appState.copyToClipboard(clipping) }
                                Button(tr("Copy as text")) { appState.copyToClipboard(clipping, plainTextOnly: true) }
                                Button(clipping.isStarred ? tr("Unfavorite") : tr("Favorite")) {
                                    appState.toggleStar(clipping)
                                }
                                if clipping.isHeuristicallySensitive {
                                    Button(clipping.shouldMaskInList ? tr("Show content") : tr("Mask content")) {
                                        appState.toggleSensitiveMask(for: clipping)
                                    }
                                }
                                Divider()
                                Button(tr("Delete"), role: .destructive) { appState.delete(clipping) }
                            }
                            .id(clipping.id)
                        }
                    }
                    .padding(.horizontal, 4)
                    .padding(.vertical, 3)
                }
                .scrollIndicators(.visible)
                .onChange(of: appState.selectedClippingID) { _, newID in
                    guard let newID else { return }
                    withAnimation(.easeInOut(duration: 0.12)) {
                        proxy.scrollTo(newID, anchor: .center)
                    }
                }
            }
        }
    }

    private var emptyTitle: String {
        switch appState.activeScope {
        case .general: return tr("No items")
        case .group: return tr("Empty group")
        }
    }

    private func rowBackground(for clipping: ClippingRecord) -> some View {
        let selected = appState.selectedClippingID == clipping.id
        return RoundedRectangle(cornerRadius: 6, style: .continuous)
            .fill(selected ? Color.accentColor.opacity(0.12) : Color.primary.opacity(0.04))
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(
                        selected ? Color.accentColor.opacity(0.85) : Color.primary.opacity(0.08),
                        lineWidth: selected ? 1.5 : 1
                    )
            )
    }

    private var emptySubtitle: String {
        switch appState.activeScope {
        case .general:
            return tr("Copies land here until you move them to a group.")
        case .group(let id):
            return tr("Use the group button on the right to move items into “{1}”.", appState.title(for: .group(id)))
        }
    }
}

private struct HeaderIconButton: View {
    let systemName: String
    let help: String
    var isActive: Bool
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(isActive ? Color.accentColor : Color.primary.opacity(0.75))
                .frame(width: 28, height: 24)
                .background(isHovered ? Color.primary.opacity(0.1) : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help(help)
    }
}

private struct PanelToolbarButton: View {
    let systemName: String
    let help: String
    var isActive: Bool
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(isActive ? Color.accentColor : Color.primary.opacity(0.82))
                .frame(width: 32, height: 24)
                .background(isHovered ? Color.primary.opacity(0.12) : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help(help)
    }
}

private struct ClippingRow: View {
    let clipping: ClippingRecord
    let index: Int
    let groups: [ClipboardGroup]
    let onAssign: (UUID?) -> Void
    @State private var isAssignPickerOpen = false

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if Preferences.showSourceAppIcons {
                SourceAppIconView(bundleID: clipping.sourceBundleID)
                    .padding(.top, 2)
            }
            rowLeadingVisual

            VStack(alignment: .leading, spacing: 3) {
                if clipping.showsImagePreview {
                    if let caption = fileOrImageCaption {
                        Text(caption)
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    } else {
                        Text(tr("Image"))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                } else if clipping.isFileCopy {
                    Text(clipping.fileDisplayLabel ?? "File")
                        .font(.system(size: 13, weight: .medium))
                        .lineLimit(2)
                    if let subtitle = fileCopySubtitle {
                        Text(subtitle)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                } else if let attributed = clipping.rtfAttributedPreview {
                    Text(attributed)
                        .font(.system(size: 13))
                        .lineSpacing(3)
                        .multilineTextAlignment(.leading)
                        .textSelection(.disabled)
                        .fixedSize(horizontal: false, vertical: true)
                        .lineLimit(8)
                } else {
                    Text(clipping.visibleListPreviewText)
                        .font(.system(size: 13))
                        .lineSpacing(3)
                        .multilineTextAlignment(.leading)
                        .textSelection(.disabled)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .trailing, spacing: 5) {
                groupAssignButton
                Text("\(index)")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary.opacity(0.6))
                    .monospacedDigit()
            }
            .padding(.top, 1)
        }
        .padding(.vertical, 5)
    }

    @ViewBuilder
    private var rowLeadingVisual: some View {
        if clipping.showsImagePreview {
            ClippingThumbnailView(
                clipping: clipping,
                height: fileOrImageCaption == nil ? 62 : 54,
                maxWidth: fileOrImageCaption == nil ? 104 : 88
            )
        } else if clipping.showsFileIcon {
            ClippingFileIconView(clipping: clipping, size: 44)
        } else if let hexColor = clipping.listHexColor {
            ClippingColorSwatch(color: hexColor, size: 16)
        }
    }

    private var groupAssignButton: some View {
        Button {
            if groups.isEmpty {
                SettingsWindowController.show()
            } else {
                isAssignPickerOpen = true
            }
        } label: {
            HStack(spacing: 4) {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(groupMarkerFill)
                    .frame(width: 10, height: 10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .strokeBorder(groupMarkerStroke, lineWidth: clipping.groupId == nil ? 1.25 : 0)
                    )
                Image(systemName: "chevron.down")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 5)
            .background(Color.primary.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.14), lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(groups.isEmpty ? tr("Create groups in Settings") : tr("Assign to a group"))
        .popover(isPresented: $isAssignPickerOpen, arrowEdge: .bottom) {
            GroupScopePickerPanel(
                groups: groups,
                assignedGroupId: clipping.groupId,
                showsShortcuts: false,
                shortcutProvider: { _ in nil },
                onPick: { groupId in onAssign(groupId) }
            )
        }
    }

    private var groupMarkerFill: Color {
        guard let groupId = clipping.groupId,
              let group = groups.first(where: { $0.id == groupId }) else {
            return Color.clear
        }
        return group.swiftUIColor
    }

    private var groupMarkerStroke: Color {
        Color.secondary.opacity(0.5)
    }

    private var fileOrImageCaption: String? {
        if clipping.isFileCopy {
            return clipping.fileDisplayLabel
        }
        guard let plain = clipping.plainText?.trimmingCharacters(in: .whitespacesAndNewlines),
              !plain.isEmpty else { return nil }
        return plain
    }

    private var fileCopySubtitle: String? {
        guard clipping.isFileCopy else { return nil }
        let urls = clipping.fileURLs
        if urls.isEmpty { return tr("File (no longer on disk)") }
        return FileClipboardSupport.listSubtitle(for: urls)
    }
}
