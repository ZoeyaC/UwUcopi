import SwiftUI
import AppKit
import SwiftData

struct ClipCard: View {
    let item: ClipItem

    @Environment(\.modelContext) private var modelContext
    @Environment(UndoStore.self) private var undoStore
    @Query(sort: \ClipFolder.createdAt) private var folders: [ClipFolder]
    @Query(filter: #Predicate<AppSettings> { $0.id == "singleton" })
    private var appSettings: [AppSettings]

    @State private var isHovering = false
    @State private var shatterActive = false
    @State private var removed = false
    @State private var showEditor = false

    private var isWindowPinned: Bool {
        appSettings.first?.windowAlwaysOnTop ?? false
    }

    /// Folders that contain this item, resolved via `itemOrder` instead of
    /// the `item.folders` relationship to avoid SwiftData lazy-fault issues.
    private var itemFolders: [ClipFolder] {
        folders.filter { $0.itemOrder.contains(item.id) }
    }

    var body: some View {
        if !removed {
            ZStack {
                Button {
                    if isWindowPinned, NSApp.currentEvent?.clickCount == 2 {
                        showEditor = true
                    } else {
                        copyToClipboard()
                    }
                } label: {
                    cardContent
                }
                .buttonStyle(PlainCardButtonStyle())
                .contextMenu {
                    Button {
                        togglePin()
                    } label: {
                        Image(systemName: item.isPinned ? "pin.slash" : "pin")
                    }

                    // Add to Folder submenu
                    if !folders.isEmpty {
                        Menu {
                            ForEach(folders) { folder in
                                let isInFolder = folder.itemOrder.contains(item.id)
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
                            Image(systemName: "folder.badge.plus")
                        }
                    }

                    Divider()

                    Button(role: .destructive) {
                        deleteItem()
                    } label: {
                        Image(systemName: "trash")
                    }
                }
                .onHover { hovering in
                    isHovering = hovering
                }
                .scaleEffect(isHovering ? 1.01 : 1.0)
                .brightness(isHovering ? 0.05 : 0)
                .overlay {
                    if isHovering {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color(red: 1.0, green: 0.45, blue: 0.55).opacity(0.06))
                            .allowsHitTesting(false)
                    }
                }
                .animation(.easeOut(duration: 0.15), value: isHovering)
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
            .sheet(isPresented: $showEditor) {
                CardEditorView(item: item)
            }
        }
    }

    // MARK: - Card Content

    private var cardContent: some View {
        VStack(spacing: 4) {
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
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(.secondary)
                    .fixedSize()
            }

            // Easter egg
            if let egg = easterEggMessage {
                Text(egg)
                    .font(.system(size: 10, weight: .regular))
                    .foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.55).opacity(0.7))
                    .italic()
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            // Folder badges
            if !itemFolders.isEmpty {
                folderBadges
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .cardBackground()
    }

    /// Easter egg messages triggered by specific clipboard content.
    private var easterEggMessage: String? {
        guard item.contentType == .text, let text = item.textContent else { return nil }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        switch trimmed {
        case "我爱你":
            return "我忠诚于你，信任于你，倾慕与你。"
        case "妈妈":
            return "小狗想我了？"
        default:
            return nil
        }
    }

    // MARK: - Folder Badges

    private var folderBadges: some View {
        HStack(spacing: 4) {
            ForEach(itemFolders) { folder in
                Text(folder.name)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .background(
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color(red: 1.0, green: 0.45, blue: 0.55).opacity(0.12))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 3)
                            .stroke(Color(red: 1.0, green: 0.45, blue: 0.55).opacity(0.2), lineWidth: 0.5)
                    )
            }
            Spacer()
        }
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

    private func deleteItem() {
        // Push undo BEFORE shatter animation starts.
        let folderIDs = itemFolders.map { $0.id }
        let data = DeletedItemData(
            id: item.id,
            contentTypeRaw: item.contentTypeRaw,
            textContent: item.textContent,
            imageData: item.imageData,
            contentHash: item.contentHash,
            createdAt: item.createdAt,
            lastCopiedAt: item.lastCopiedAt,
            isPinned: item.isPinned,
            unpinnedAt: item.unpinnedAt,
            folderIDs: folderIDs
        )
        undoStore.push(.delete(itemData: data))
        shatterActive = true
    }

    private func copyToClipboard() {
        // If the card was edited to be empty, auto-delete on click.
        if item.contentType == .text,
           let text = item.textContent,
           text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            deleteItem()
            return
        }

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
        // Auto-hide when window is NOT pinned.
        if !isWindowPinned {
            NotificationCenter.default.post(name: .hidePopupWindow, object: nil)
        }
    }

    private func togglePin() {
        // Push undo BEFORE making the change.
        undoStore.push(.pin(itemID: item.id))
        withAnimation(.spring(response: 0.15, dampingFraction: 0.8)) {
            item.isPinned.toggle()
            item.unpinnedAt = item.isPinned ? nil : Date()
        }
        try? modelContext.save()
    }

    private func toggleFolder(_ folder: ClipFolder) {
        let isInFolder = folder.itemOrder.contains(item.id)
        if isInFolder {
            // Removing from folder — push undo (wasAdd = false means it was a remove)
            undoStore.push(.folder(itemID: item.id, folderID: folder.id, wasAdd: false))
            if let idx = item.folders.firstIndex(where: { $0.id == folder.id }) {
                item.folders.remove(at: idx)
            }
            folder.removeItem(item)
            if item.folders.isEmpty {
                item.unpinnedAt = Date()
            }
        } else {
            // Adding to folder — push undo (wasAdd = true)
            undoStore.push(.folder(itemID: item.id, folderID: folder.id, wasAdd: true))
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
