import SwiftUI

/// Sidebar showing app list, search field, banners, summary, and filters.
struct SidebarView: View {
    @Environment(ScannerViewModel.self) private var viewModel
    @State private var showRiskPopover = false
    @State private var showPermissionPopover = false

    var body: some View {
        @Bindable var vm = viewModel
        Group {
            if viewModel.isScanning {
                VStack(spacing: 12) {
                    ProgressView()
                        .controlSize(.large)
                    Text("Scanning…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(spacing: 0) {
                    if viewModel.lastScanDate != nil {
                        searchField
                    }

                    if !viewModel.hasFullDiskAccess && viewModel.lastScanDate != nil {
                        FDABannerView()
                    }

                    if let warning = viewModel.dbWarning {
                        dbWarningBanner(warning)
                    }

                    if viewModel.lastScanDate != nil {
                        summaryBar
                        RiskFilterButton(showPopover: $showRiskPopover)
                        PermissionFilterButton(showPopover: $showPermissionPopover)
                    }

                    List(viewModel.filteredApps, selection: $vm.selectedAppID) { app in
                        AppRowView(app: app)
                            .tag(app.id)
                    }
                    .listStyle(.sidebar)
                }
            }
        }
        .frame(minWidth: 300)
    }

    // MARK: - Search Field

    private var searchField: some View {
        @Bindable var vm = viewModel
        return HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .font(.caption)
            TextField("Filter apps…", text: $vm.searchText)
            .textFieldStyle(.plain)
            .font(.caption)
            if !viewModel.searchText.isEmpty {
                Button {
                    viewModel.searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                        .font(.caption)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 6).fill(.quaternary.opacity(0.5)))
        .padding(.horizontal, 8)
        .padding(.top, 8)
        .padding(.bottom, 4)
    }

    // MARK: - DB Warning Banner

    private func dbWarningBanner(_ message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.yellow)
                .font(.caption)
            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Button {
                viewModel.dbWarning = nil
            } label: {
                Image(systemName: "xmark")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.yellow.opacity(0.08))
    }

    // MARK: - Summary Bar

    private var summaryBar: some View {
        let s = viewModel.summary
        return HStack(spacing: 6) {
            Text("\(s.total) apps")
                .font(.caption)
                .foregroundStyle(.secondary)

            Spacer()

            if s.critical > 0 { summaryChip("\(s.critical)", level: .critical) }
            if s.high > 0 { summaryChip("\(s.high)", level: .high) }
            if s.elevated > 0 { summaryChip("\(s.elevated)", level: .elevated) }
            if s.moderate > 0 { summaryChip("\(s.moderate)", level: .moderate) }
            if s.low > 0 { summaryChip("\(s.low)", level: .low) }
            if s.none > 0 { summaryChip("\(s.none)", level: .none) }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.bar)
    }

    private func summaryChip(_ count: String, level: RiskLevel) -> some View {
        Text(count)
            .font(.caption2.weight(.bold))
            .padding(.horizontal, 5)
            .padding(.vertical, 1)
            .background(level.color.opacity(0.15))
            .foregroundStyle(level.color)
            .clipShape(Capsule())
            .help("\(count) \(level.displayName)")
    }
}
