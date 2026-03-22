import SwiftUI

// MARK: - FDA Banner

/// Warning banner shown when Full Disk Access is not granted.
struct FDABannerView: View {
    @Environment(ScannerViewModel.self) private var viewModel

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
                .font(.caption)

            Text("Grant Full Disk Access for complete results")
                .font(.caption)
                .foregroundStyle(.secondary)

            Spacer()

            Button("Open Settings") {
                viewModel.openPrivacySettings()
            }
            .buttonStyle(.borderless)
            .font(.caption)
            .help("Open Full Disk Access settings")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.orange.opacity(0.08))
    }
}

// MARK: - Risk Filter

/// Button + popover for filtering apps by risk level.
struct RiskFilterButton: View {
    @Environment(ScannerViewModel.self) private var viewModel
    @Binding var showPopover: Bool

    private var label: String {
        let selected = viewModel.filterLevels
        if selected.isEmpty {
            return "All"
        } else if selected.count == 1, let first = selected.first {
            return first.displayName
        } else {
            return "\(selected.count) selected"
        }
    }

    var body: some View {
        let isActive = !viewModel.filterLevels.isEmpty
        Button {
            showPopover.toggle()
        } label: {
            HStack(spacing: 5) {
                Image(systemName: isActive
                      ? "line.3.horizontal.decrease.circle.fill"
                      : "line.3.horizontal.decrease.circle")
                Text("Risk: \(label)")
                    .font(.caption)
                Spacer()
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption2)
            }
            .foregroundStyle(isActive ? Color.white : Color.primary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isActive ? AnyShapeStyle(.tint) : AnyShapeStyle(.quaternary.opacity(0.5)))
            )
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .popover(isPresented: $showPopover, arrowEdge: .bottom) {
            riskPopoverContent
        }
    }

    private var riskPopoverContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Filter by Risk")
                    .font(.headline)
                Spacer()
                if !viewModel.filterLevels.isEmpty {
                    Button("Clear") {
                        viewModel.filterLevels.removeAll()
                    }
                    .font(.caption)
                    .buttonStyle(.borderless)
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 10)
            .padding(.bottom, 6)

            Divider()

            VStack(alignment: .leading, spacing: 2) {
                ForEach([RiskLevel.critical, .high, .elevated, .moderate, .low], id: \.self) { level in
                    Button {
                        if viewModel.filterLevels.contains(level) {
                            viewModel.filterLevels.remove(level)
                        } else {
                            viewModel.filterLevels.insert(level)
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: viewModel.filterLevels.contains(level)
                                  ? "checkmark.circle.fill"
                                  : "circle")
                                .foregroundStyle(viewModel.filterLevels.contains(level)
                                                 ? Color.accentColor
                                                 : Color.secondary)
                                .font(.body)
                            Circle()
                                .fill(level.color)
                                .frame(width: 8, height: 8)
                            Text(level.displayName)
                                .font(.callout)
                            Spacer()
                        }
                        .contentShape(Rectangle())
                        .padding(.vertical, 4)
                        .padding(.horizontal, 12)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 4)
        }
        .frame(width: 200)
    }
}

// MARK: - Permission Filter

/// Button + popover for filtering apps by permission type.
struct PermissionFilterButton: View {
    @Environment(ScannerViewModel.self) private var viewModel
    @Binding var showPopover: Bool

    private var label: String {
        let selected = viewModel.filterPermissions
        if selected.isEmpty {
            return "All"
        } else if selected.count == 1, let first = selected.first {
            return first.displayName
        } else {
            return "\(selected.count) selected"
        }
    }

    var body: some View {
        let isActive = !viewModel.filterPermissions.isEmpty
        Button {
            showPopover.toggle()
        } label: {
            HStack(spacing: 5) {
                Image(systemName: isActive
                      ? "lock.shield.fill"
                      : "lock.shield")
                Text("Permission: \(label)")
                    .font(.caption)
                Spacer()
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption2)
            }
            .foregroundStyle(isActive ? Color.white : Color.primary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isActive ? AnyShapeStyle(.tint) : AnyShapeStyle(.quaternary.opacity(0.5)))
            )
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .popover(isPresented: $showPopover, arrowEdge: .bottom) {
            permissionPopoverContent
        }
    }

    private var permissionPopoverContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Filter by Permission")
                    .font(.headline)
                Spacer()
                if !viewModel.filterPermissions.isEmpty {
                    Button("Clear") {
                        viewModel.filterPermissions.removeAll()
                    }
                    .font(.caption)
                    .buttonStyle(.borderless)
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 10)
            .padding(.bottom, 6)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(viewModel.availablePermissions) { service in
                        Button {
                            if viewModel.filterPermissions.contains(service) {
                                viewModel.filterPermissions.remove(service)
                            } else {
                                viewModel.filterPermissions.insert(service)
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: viewModel.filterPermissions.contains(service)
                                      ? "checkmark.circle.fill"
                                      : "circle")
                                    .foregroundStyle(viewModel.filterPermissions.contains(service)
                                                     ? Color.accentColor
                                                     : Color.secondary)
                                    .font(.body)
                                Label(service.displayName, systemImage: service.systemImage)
                                    .font(.callout)
                                Spacer()
                            }
                            .contentShape(Rectangle())
                            .padding(.vertical, 4)
                            .padding(.horizontal, 12)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 4)
            }
            .frame(maxHeight: 300)
        }
        .frame(width: 240)
    }
}
