import SwiftUI
import AppKit

struct ClipCard: View {
    let item: ClipItem

    @Environment(\.modelContext) private var modelContext

    @State private var isHovering = false

    var body: some View {
        HStack(spacing: 10) {
            // Pin indicator
            if item.isPinned {
                Image(systemName: "pin.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.55))
                    .rotationEffect(.degrees(45))
            }

            // Content
            contentView
                .lineLimit(3)
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer(minLength: 8)

            // Timestamp
            Text(item.lastCopiedAt.clipboardTimestamp)
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(.secondary)
                .fixedSize()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .cardBackground()
        .scaleEffect(isHovering ? 1.01 : 1.0)
        .brightness(isHovering ? 0.03 : 0)
        .animation(.easeOut(duration: 0.15), value: isHovering)
        .onHover { hovering in
            isHovering = hovering
        }
        .onTapGesture {
            copyToClipboard()
        }
        .contextMenu {
            Button {
                copyToClipboard()
            } label: {
                Label("Copy", systemImage: "doc.on.doc")
            }

            Divider()

            Button {
                togglePin()
            } label: {
                Label(
                    item.isPinned ? "Unpin" : "Pin to Top",
                    systemImage: item.isPinned ? "pin.slash" : "pin"
                )
            }

            // TODO Phase 6: Add to Folder submenu

            Divider()

            Button(role: .destructive) {
                deleteItem()
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    // MARK: - Content

    @ViewBuilder
    private var contentView: some View {
        switch item.contentType {
        case .text:
            if let text = item.textContent {
                Text(text)
                    .font(.system(size: 13))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
            }
        case .image:
            if let data = item.imageData,
               let nsImage = NSImage(data: data) {
                Image(nsImage: nsImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxHeight: 80)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            } else {
                Text("[Image]")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Actions

    private func copyToClipboard() {
        let pb = NSPasteboard.general
        pb.clearContents()
        switch item.contentType {
        case .text:
            if let text = item.textContent {
                pb.setString(text, forType: .string)
            }
        case .image:
            if let data = item.imageData {
                pb.setData(data, forType: .png)
            }
        }
    }

    private func togglePin() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            item.isPinned.toggle()
            // Start / reset the auto-delete countdown when unpinned.
            item.unpinnedAt = item.isPinned ? nil : Date()
        }
        try? modelContext.save()
    }

    private func deleteItem() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            modelContext.delete(item)
        }
        try? modelContext.save()
    }
}
