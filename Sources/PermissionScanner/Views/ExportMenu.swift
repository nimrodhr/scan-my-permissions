import SwiftUI

/// A simple export options popover.
struct ExportMenu: View {
    let onCSV: () -> Void
    let onHTML: () -> Void
    @Binding var redactPII: Bool

    var body: some View {
        Menu {
            Toggle("Redact Personal Info", isOn: $redactPII)

            Divider()

            Button {
                onCSV()
            } label: {
                Label("Export as CSV", systemImage: "tablecells")
            }

            Button {
                onHTML()
            } label: {
                Label("Export as HTML", systemImage: "doc.richtext")
            }
        } label: {
            Label("Export", systemImage: "square.and.arrow.up")
        }
    }
}
