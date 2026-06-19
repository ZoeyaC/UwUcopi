import SwiftUI
import SwiftData

struct TimelineView: View {
    @Query(sort: \ClipItem.lastCopiedAt, order: .reverse)
    private var items: [ClipItem]

    /// Search filter bound to the search bar in ContentView.
    var searchQuery: String = ""

    var body: some View {
        if filteredItems.isEmpty && pinnedItems.isEmpty {
            emptyState
        } else {
            ScrollView {
                LazyVStack(spacing: 8) {
                    // Pinned section
                    PinnedSection(items: pinnedItems)

                    // Timeline
                    ForEach(unpinnedItems) { item in
                        ClipCard(item: item)
                            .transition(
                                .opacity
                                .combined(with: .scale(scale: 0.95))
                            )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: filteredItems.map(\.id))
            }
        }
    }

    // MARK: - Filtering

    private var filteredItems: [ClipItem] {
        guard !searchQuery.isEmpty else { return items }
        return items.filter { item in
            item.textContent?.localizedCaseInsensitiveContains(searchQuery) ?? false
        }
    }

    private var pinnedItems: [ClipItem] {
        filteredItems.filter(\.isPinned)
    }

    private var unpinnedItems: [ClipItem] {
        filteredItems.filter { !$0.isPinned }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer()
            HeartIcon()
                .stroke(Color(red: 1.0, green: 0.82, blue: 0.86).opacity(0.5), lineWidth: 2)
                .frame(width: 48, height: 48)
            Text(searchQuery.isEmpty
                 ? "No clipboard history yet"
                 : "No results for \"\(searchQuery)\"")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
            Text(searchQuery.isEmpty
                 ? "Start copying! (◕ᴗ◕✿)"
                 : "Try a different keyword")
                .font(.system(size: 12))
                .foregroundStyle(.secondary.opacity(0.7))
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
