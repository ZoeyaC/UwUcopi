import SwiftUI

struct ContentView: View {
    @State private var clickCount = 0
    @State private var searchQuery = ""

    var body: some View {
        VStack(spacing: 12) {
            // Diagnostic: does a simple button work?
            Button("👆 Click me (\(clickCount))") {
                clickCount += 1
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString("Copied! #\(clickCount)", forType: .string)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

            // Diagnostic: does a plain text field work?
            TextField("Type here...", text: $searchQuery)
                .textFieldStyle(.roundedBorder)
                .frame(maxWidth: 200)

            Text("You typed: \(searchQuery.isEmpty ? "—" : searchQuery)")
                .foregroundStyle(.secondary)

            Divider()

            // Diagnostic: does a ScrollView work?
            ScrollView {
                VStack(spacing: 8) {
                    ForEach(1...20, id: \.self) { i in
                        HStack {
                            Text("Row \(i)")
                            Spacer()
                            Text("swipe →")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                        }
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(.ultraThinMaterial)
                        )
                        .contextMenu {
                            Button("Copy row \(i)") {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString("Row \(i)", forType: .string)
                            }
                        }
                    }
                }
                .padding()
            }
            .frame(maxHeight: 300)
        }
        .frame(minWidth: 300, minHeight: 400)
        .padding()
    }
}
