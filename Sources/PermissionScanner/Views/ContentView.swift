import SwiftUI

struct ContentView: View {
    @Environment(ScannerViewModel.self) private var viewModel

    var body: some View {
        Group {
            if viewModel.showWelcome {
                WelcomeView(
                    hasFullDiskAccess: viewModel.hasFullDiskAccess,
                    onOpenSettings: { viewModel.openFullDiskAccessSettings() },
                    onContinue: { Task { await viewModel.dismissWelcomeAndScan() } }
                )
            } else {
                NavigationSplitView {
                    SidebarView()
                } detail: {
                    detail
                }
                .toolbar { toolbarContent }
            }
        }
        .task {
            viewModel.checkFullDiskAccess()
        }
        // NOTE: Uses Combine's NotificationCenter publisher via .onReceive because
        // there is no pure SwiftUI equivalent for observing NSApplication lifecycle
        // notifications. This is the only Combine usage in the codebase.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            viewModel.checkFullDiskAccess()
        }
    }

    // MARK: - Detail

    private var detail: some View {
        Group {
            if let app = viewModel.selectedApp {
                PermissionDetailView(app: app) { service in
                    viewModel.openSettings(for: service)
                }
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "shield.lefthalf.filled")
                        .font(.system(size: 40))
                        .foregroundStyle(.tertiary)
                    Text("Select an app to view its permissions")
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button {
                Task { await viewModel.scan() }
            } label: {
                Label("Scan", systemImage: "arrow.clockwise")
            }
            .disabled(viewModel.isScanning)
            .help("Rescan permissions")
        }

        ToolbarItem(placement: .primaryAction) {
            ExportMenu(
                onCSV: { viewModel.exportCSV() },
                onHTML: { viewModel.exportHTML() },
                redactPII: Binding(
                    get: { viewModel.redactPII },
                    set: { viewModel.redactPII = $0 }
                )
            )
            .disabled(viewModel.apps.isEmpty)
            .help("Export scan results")
        }
    }
}
