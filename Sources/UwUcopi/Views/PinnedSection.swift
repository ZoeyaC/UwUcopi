import SwiftUI

struct PinnedSection: View {
    let items: [ClipItem]

    var body: some View {
        if items.isEmpty { EmptyView() }

        VStack(spacing: 0) {
            // Divider
            divider

            // Section header
            HStack {
                Image(systemName: "pin.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.55))
                    .rotationEffect(.degrees(45))
                Text("Pinned")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(items.count)")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary.opacity(0.6))
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 6)

            // Pinned cards
            ForEach(items) { item in
                ClipCard(item: item)
                    .padding(.horizontal, 4)
            }

            divider
        }
    }

    private var divider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.08))
            .frame(height: 1)
            .padding(.horizontal, 16)
    }
}
