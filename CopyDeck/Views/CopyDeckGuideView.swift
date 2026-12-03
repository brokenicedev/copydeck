import DeckDesign
import DeckLocalization
import SwiftUI

/// Sidebar + article layout (same pattern as AgentDeck’s guide).
struct CopyDeckGuideView: View {
    @EnvironmentObject private var appState: AppState
    @State private var topic: CopyDeckGuideTopic = .start
    @State private var search = ""

    private var topics: [CopyDeckGuideTopic] {
        let query = search.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return CopyDeckGuideTopic.allCases }
        return CopyDeckGuideTopic.allCases.filter {
            $0.searchableText.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        ZStack {
            ThemeBackground()
            HStack(spacing: 0) {
                sidebar
                Divider()
                article
            }
        }
        .appThemed()
        .id(appState.language)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(tr("Help"))
                .font(.system(size: 15, weight: .bold))
                .padding(.horizontal, 8)
                .padding(.top, 28)
            FilterField(tr("Search help"), text: $search, maxWidth: nil)
                .padding(.horizontal, 4)
            ScrollView {
                VStack(spacing: 2) {
                    ForEach(topics) { item in
                        topicRow(item)
                    }
                    if topics.isEmpty {
                        Text(tr("No results"))
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .padding(.top, 20)
                    }
                }
            }
        }
        .padding(.horizontal, 10)
        .frame(width: 240)
        .background(DeckStyle.cardBackground.opacity(0.55))
    }

    private func topicRow(_ item: CopyDeckGuideTopic) -> some View {
        let selected = topic == item
        return Button {
            topic = item
        } label: {
            HStack(spacing: 9) {
                Image(systemName: item.symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(item.color)
                    .frame(width: 22, height: 22)
                Text(item.title)
                    .font(.system(size: 13, weight: selected ? .semibold : .medium))
                    .foregroundStyle(selected ? DeckStyle.accent : Color.primary)
                Spacer()
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(selected ? DeckStyle.accent.opacity(0.18) : Color.clear)
            )
            .contentShape(RoundedRectangle(cornerRadius: 9))
        }
        .buttonStyle(.plain)
    }

    private var article: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 14) {
                    Image(systemName: topic.symbol)
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundStyle(topic.color)
                    Text(topic.title)
                        .font(.title.weight(.bold))
                }
                Text(topic.bodyText)
                    .font(.callout)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                navButtons
            }
            .padding(.horizontal, 36)
            .padding(.top, 32)
            .padding(.bottom, 28)
            .frame(maxWidth: 680, alignment: .leading)
        }
        .id(topic)
    }

    private var navButtons: some View {
        let all = CopyDeckGuideTopic.allCases
        let index = all.firstIndex(of: topic) ?? 0
        return HStack {
            if index > 0 {
                Button {
                    topic = all[index - 1]
                } label: {
                    Label(all[index - 1].title, systemImage: "chevron.left")
                }
                .buttonStyle(.bordered)
            }
            Spacer()
            if index < all.count - 1 {
                Button {
                    topic = all[index + 1]
                } label: {
                    HStack(spacing: 6) {
                        Text(all[index + 1].title)
                        Image(systemName: "chevron.right")
                    }
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(.top, 12)
    }
}