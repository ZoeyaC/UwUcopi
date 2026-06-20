import SwiftUI

struct PinnedSection: View {
    let items: [ClipItem]

    var body: some View {
        if items.isEmpty { EmptyView() }

        VStack(spacing: 0) {
            // Pinned cards
            ForEach(items) { item in
                ClipCard(item: item)
                    .onDrag {
                        NSItemProvider(object: item.id.uuidString as NSString)
                    }
                    .padding(.horizontal, 4)
            }

            // Thin separator between pinned and unpinned
            divider
        }
    }

    private var divider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.08))
            .frame(height: 1)
            .padding(.horizontal, 14)
    }
}
