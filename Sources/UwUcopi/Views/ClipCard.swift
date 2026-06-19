import SwiftUI
import AppKit
import SwiftData

struct ClipCard: View {
    let item: ClipItem

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ClipFolder.createdAt) private var folders: [ClipFolder]

    @State private var isHovering = false
    @State private var shatterActive = false
    @State private var removed = false

    var body: some View {
        if !removed {
            ZStack {
                Button {
                    copyToClipboard()
                } label: {
                    cardContent
                }
                .buttonStyle(PlainCardButtonStyle())
                .contextMenu {
                    Button {
                        togglePin()
                    } label: {
                        Label(
                            item.isPinned ? "Unpin" : "Pin to Top",
                            systemImage: item.isPinned ? "pin.slash" : "pin"
                        )
                    }

                    // Add to Folder submenu
                    if !folders.isEmpty {
                        Menu {
                            ForEach(folders) { folder in
                                let isInFolder = item.folders.contains(where: { $0.id == folder.id })
                                Button {
                                    toggleFolder(folder)
                                } label: {
                                    if isInFolder {
                                        Label(folder.name, systemImage: "checkmark")
                                    } else {
                                        Text(folder.name)
                                    }
                                }
                            }
                        } label: {
                            Label("Add to Folder", systemImage: "folder.badge.plus")
                        }
                    }

                    Divider()

                    Button(role: .destructive) {
                        shatterActive = true
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
                .onHover { hovering in
                    isHovering = hovering
                }
                .scaleEffect(isHovering ? 1.01 : 1.0)
                .brightness(isHovering ? 0.03 : 0)
                .animation(.easeOut(duration: 0.12), value: isHovering)
                .opacity(shatterActive ? 0 : 1)  // card fades as shatter begins

                // Shatter overlay — starts instantly
                CardShatter(isActive: shatterActive) {
                    // After shatter animation: remove card; SwiftUI animates the gap closure.
                    withAnimation(.easeInOut(duration: 0.2)) {
                        removed = true
                    }
                    modelContext.delete(item)
                    try? modelContext.save()
                }
            }
        }
    }

    // MARK: - Card Content

    private var cardContent: some View {
        HStack(spacing: 6) {
            if item.isPinned {
                Image(systemName: "pin.fill")
                    .font(.system(size: 8))
                    .foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.55))
                    .rotationEffect(.degrees(45))
            }

            contentPreview
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer(minLength: 6)

            Text(item.lastCopiedAt.clipboardTimestamp)
                .font(.system(size: 10, weight: .regular))
                .foregroundStyle(.secondary)
                .fixedSize()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .cardBackground()
    }

    @ViewBuilder
    private var contentPreview: some View {
        switch item.contentType {
        case .text:
            if let text = item.textContent {
                Text(text)
                    .font(.system(size: 12))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
            }
        case .image:
            if let data = item.imageData,
               let nsImage = NSImage(data: data) {
                Image(nsImage: nsImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxHeight: 60)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            } else {
                Text("[Image]")
                    .font(.system(size: 12))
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
        // Auto-hide the popup and paste into the previous app.
        NotificationCenter.default.post(name: .pasteAndHide, object: nil)
    }

    private func togglePin() {
        withAnimation(.spring(response: 0.15, dampingFraction: 0.8)) {
            item.isPinned.toggle()
            item.unpinnedAt = item.isPinned ? nil : Date()
        }
        try? modelContext.save()
    }

    private func toggleFolder(_ folder: ClipFolder) {
        if let idx = item.folders.firstIndex(where: { $0.id == folder.id }) {
            // Remove from folder
            item.folders.remove(at: idx)
            folder.removeItem(item)
            if item.folders.isEmpty {
                item.unpinnedAt = Date()
            }
        } else {
            // Add to folder
            item.folders.append(folder)
            folder.addItem(item)
            item.unpinnedAt = nil
        }
        try? modelContext.save()
    }
}

// MARK: - Styles

private struct PlainCardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.85 : 1.0)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }
}
