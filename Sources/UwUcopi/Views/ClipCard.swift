import SwiftUI
import AppKit

struct ClipCard: View {
    let item: ClipItem

    @Environment(\.modelContext) private var modelContext

    @State private var isHovering = false

    var body: some View {
        Button {
            copyToClipboard()
        } label: {
            cardContent
        }
        .buttonStyle(PlainCardButtonStyle())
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

            Divider()

            Button(role: .destructive) {
                deleteItem()
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
        .onHover { hovering in
            isHovering = hovering
        }
        .scaleEffect(isHovering ? 1.01 : 1.0)
        .brightness(isHovering ? 0.03 : 0)
        .animation(.easeOut(duration: 0.15), value: isHovering)
    }

    // MARK: - Card Content

    private var cardContent: some View {
        HStack(spacing: 10) {
            if item.isPinned {
                Image(systemName: "pin.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.55))
                    .rotationEffect(.degrees(45))
            }

            contentPreview
                .lineLimit(3)
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer(minLength: 8)

            Text(item.lastCopiedAt.clipboardTimestamp)
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(.secondary)
                .fixedSize()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .cardBackground()
    }

    @ViewBuilder
    private var contentPreview: some View {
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

// MARK: - Styles

private struct PlainCardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.85 : 1.0)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}
