import SwiftUI
import SwiftData

struct TimelineView: View {
    @Query(sort: \ClipItem.lastCopiedAt, order: .reverse)
    private var items: [ClipItem]

    /// Optional search filter (wired in Phase 5).
    var searchQuery: String = ""

    var body: some View {
        if filteredItems.isEmpty {
            emptyState
        } else {
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(filteredItems) { item in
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

    // MARK: - Filtered Items

    private var filteredItems: [ClipItem] {
        guard !searchQuery.isEmpty else { return items }
        return items.filter { item in
            item.textContent?.localizedCaseInsensitiveContains(searchQuery) ?? false
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer()
            HeartIcon()
                .stroke(Color(red: 1.0, green: 0.82, blue: 0.86).opacity(0.5), lineWidth: 2)
                .frame(width: 48, height: 48)
            Text("No clipboard history yet")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
            Text("Start copying! (◕ᴗ◕✿)")
                .font(.system(size: 12))
                .foregroundStyle(.secondary.opacity(0.7))
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
