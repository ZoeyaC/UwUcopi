import SwiftUI

/// A simple text editor for clipboard items, opened by double-clicking a card
/// while the popup window is pinned.
struct CardEditorView: View {
    let item: ClipItem

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var editedText: String
    @State private var hasChanges = false

    init(item: ClipItem) {
        self.item = item
        _editedText = State(initialValue: item.textContent ?? "")
    }

    var body: some View {
        VStack(spacing: 0) {
            // Title bar
            HStack {
                Text("Edit Clip")
                    .font(.system(size: 14, weight: .semibold))
                Spacer()
                Button("Cancel") { dismiss() }
                    .buttonStyle(.borderless)
                    .controlSize(.small)
                Button("Save") {
                    save()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .tint(Color(red: 1.0, green: 0.45, blue: 0.55))
                .disabled(!hasChanges)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            Divider()

            // Text editor with glass-friendly background
            TextEditor(text: $editedText)
                .font(.system(size: 13))
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(.ultraThinMaterial)
                )
                .scrollContentBackground(.hidden)
                .padding(12)
                .onChange(of: editedText) { _, _ in
                    hasChanges = true
                }
        }
        .frame(width: 440, height: 340)
        .glassBackground()
        .padding(5)
    }

    private func save() {
        item.textContent = editedText
        item.lastCopiedAt = Date()  // bump to top of timeline
        try? modelContext.save()
        dismiss()
    }
}
