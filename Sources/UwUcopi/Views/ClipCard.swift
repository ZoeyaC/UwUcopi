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
        .onRightClick { point in
            showNativeContextMenu(at: point)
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

    // MARK: - Native Context Menu

    private func showNativeContextMenu(at point: CGPoint) {
        let menu = NSMenu()

        // Copy
        let copyItem = NSMenuItem(title: "Copy", action: nil, keyEquivalent: "")
        menu.addItem(copyItem)

        menu.addItem(.separator())

        // Pin / Unpin
        let pinTitle = item.isPinned ? "Unpin" : "Pin to Top"
        let pinItem = NSMenuItem(title: pinTitle, action: nil, keyEquivalent: "")
        menu.addItem(pinItem)

        menu.addItem(.separator())

        // Delete
        let deleteItem = NSMenuItem(title: "Delete", action: nil, keyEquivalent: "")
        deleteItem.attributedTitle = NSAttributedString(
            string: "Delete",
            attributes: [.foregroundColor: NSColor.systemRed]
        )
        menu.addItem(deleteItem)

        // Use a handler object to bridge menu actions back to Swift.
        let handler = MenuHandler {
            self.copyToClipboard()
        } pin: {
            self.togglePin()
        } delete: {
            self.deleteItem()
        }

        // Associate handler with each item and wire up the action.
        let actions: [(NSMenuItem, Selector)] = [
            (copyItem, #selector(MenuHandler.copyAction)),
            (pinItem, #selector(MenuHandler.pinAction)),
            (deleteItem, #selector(MenuHandler.deleteAction)),
        ]
        for (item, selector) in actions {
            item.target = handler
            item.action = selector
        }

        // Keep handler alive by storing it as the menu's representedObject.
        // (menu itself is autoreleased after popUp, so handler lives long enough.)
        objc_setAssociatedObject(menu, "handler", handler, .OBJC_ASSOCIATION_RETAIN)

        menu.popUp(positioning: nil, at: point, in: NSApp.keyWindow?.contentView)
    }
}

// MARK: - Right-Click Detection

private struct RightClickModifier: ViewModifier {
    let action: (CGPoint) -> Void

    func body(content: Content) -> some View {
        content.overlay {
            RightClickCatcher(action: action)
                .allowsHitTesting(true)
        }
    }
}

private struct RightClickCatcher: NSViewRepresentable {
    let action: (CGPoint) -> Void

    func makeNSView(context: Context) -> RightClickNSView {
        let view = RightClickNSView()
        view.onRightClick = action
        return view
    }

    func updateNSView(_ nsView: RightClickNSView, context: Context) {
        nsView.onRightClick = action
    }
}

private final class RightClickNSView: NSView {
    var onRightClick: ((CGPoint) -> Void)?

    override func mouseDown(with event: NSEvent) {
        // Don't handle left clicks — pass through to the view below.
        if let superview = superview {
            let localPoint = superview.convert(event.locationInWindow, from: nil)
            if let target = superview.hitTest(localPoint), target != self {
                target.mouseDown(with: event)
                return
            }
        }
        super.mouseDown(with: event)
    }

    override func rightMouseDown(with event: NSEvent) {
        guard let window = window else { return }
        let point = window.contentView?.convert(event.locationInWindow, from: nil) ?? event.locationInWindow
        onRightClick?(point)
    }
}

private extension View {
    func onRightClick(action: @escaping (CGPoint) -> Void) -> some View {
        modifier(RightClickModifier(action: action))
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

// MARK: - Menu Handler (bridges NSMenu → Swift closures)

private final class MenuHandler: NSObject {
    let copyBlock: () -> Void
    let pinBlock: () -> Void
    let deleteBlock: () -> Void

    init(copy: @escaping () -> Void,
         pin: @escaping () -> Void,
         delete: @escaping () -> Void) {
        self.copyBlock = copy
        self.pinBlock = pin
        self.deleteBlock = delete
    }

    @objc func copyAction()   { copyBlock() }
    @objc func pinAction()    { pinBlock() }
    @objc func deleteAction() { deleteBlock() }
}
