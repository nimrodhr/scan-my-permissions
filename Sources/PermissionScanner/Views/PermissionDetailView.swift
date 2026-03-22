import SwiftUI

/// Detail panel showing a selected app's full permission list.
struct PermissionDetailView: View {
    let app: AppInfo
    let onOpenSettings: (TCCServiceKind) -> Void

    @State private var showScoringInfo = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Header
                header

                // App info section
                appInfoSection

                Divider()

                // Permission list
                if app.permissions.isEmpty {
                    noPermissionsView
                } else {
                    permissionsList
                }
            }
            .padding(20)
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 14) {
            if let icon = app.icon {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 48, height: 48)
            } else {
                Image(systemName: "app")
                    .resizable()
                    .frame(width: 48, height: 48)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(app.displayName)
                        .font(.title2.weight(.semibold))
                    RiskBadgeView(level: app.riskLevel)
                }

                if app.riskScore > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "shield.fill")
                            .font(.caption)
                            .foregroundStyle(app.riskLevel.color)
                        Text("Risk Score: \(app.riskScore)")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                        Button {
                            showScoringInfo.toggle()
                        } label: {
                            Image(systemName: "questionmark.circle.fill")
                                .font(.system(size: 13))
                                .foregroundStyle(.blue)
                        }
                        .buttonStyle(.plain)
                        .popover(isPresented: $showScoringInfo, arrowEdge: .bottom) {
                            scoringExplanation
                        }
                    }
                }
            }
        }
    }

    // MARK: - Scoring Explanation Popover

    private var scoringExplanation: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("How Risk Scoring Works")
                .font(.headline)

            Text("Each permission is assigned a weight based on its sensitivity:")
                .font(.caption)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 4) {
                scoringRow("Critical (Full Disk Access, Screen Recording)", weight: 10)
                scoringRow("High (Accessibility, Input Monitoring)", weight: 8)
                scoringRow("High (Camera, Microphone)", weight: 6)
                scoringRow("Medium (Automation, Local Network)", weight: 4)
                scoringRow("Low (Contacts, Calendar, Photos, etc.)", weight: 2)
            }

            Divider()

            Text("Allowed permissions add their full weight. Limited permissions add half. Denied permissions add nothing.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Text("Bonus: +10 if Screen Recording + Accessibility + Input Monitoring are all allowed (surveillance risk). +5 for Full Disk Access.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Divider()

            VStack(alignment: .leading, spacing: 2) {
                Text("Score Ranges:")
                    .font(.caption.weight(.semibold))
                Text("0 = None  ·  1-5 = Low  ·  6-15 = Moderate  ·  16-25 = Elevated  ·  26-40 = High  ·  41+ = Critical")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .frame(width: 340)
    }

    private func scoringRow(_ label: String, weight: Int) -> some View {
        HStack {
            Text(label)
                .font(.caption2)
            Spacer()
            Text("+\(weight)")
                .font(.caption2.monospaced().weight(.semibold))
        }
    }

    // MARK: - App Info Section

    private var appInfoSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Bundle ID
            HStack(alignment: .top, spacing: 0) {
                Label("Bundle ID", systemImage: "shippingbox")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 120, alignment: .leading)

                Text(app.id)
                    .font(.caption.monospaced())
                    .textSelection(.enabled)

                Spacer()
            }

            // Version
            HStack(alignment: .top, spacing: 0) {
                Label("Version", systemImage: "tag")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 120, alignment: .leading)

                Text(app.version)
                    .font(.caption)

                Spacer()
            }

            // Path (only for apps found on disk)
            if app.path.path != "/" {
                HStack(alignment: .top, spacing: 0) {
                    Label("Location", systemImage: "folder")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 120, alignment: .leading)

                    Text(app.path.path)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                        .lineLimit(2)

                    Spacer(minLength: 8)

                    Button {
                        NSWorkspace.shared.activateFileViewerSelecting([app.path])
                    } label: {
                        Label("Reveal", systemImage: "arrow.right.circle")
                            .font(.caption)
                    }
                    .buttonStyle(.borderless)
                    .help("Reveal in Finder")
                }
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 8).fill(.quaternary.opacity(0.3)))
    }

    // MARK: - Permissions List

    private var permissionsList: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Permissions")
                .font(.headline)
                .padding(.bottom, 4)

            ForEach(app.permissions.sorted { $0.service.riskWeight > $1.service.riskWeight }) { perm in
                permissionRow(perm)
            }
        }
    }

    private func permissionRow(_ perm: PermissionEntry) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 10) {
                Image(systemName: perm.service.systemImage)
                    .frame(width: 20)
                    .foregroundStyle(.secondary)

                VStack(alignment: .leading, spacing: 1) {
                    Text(perm.service.displayName)
                        .font(.body)

                    HStack(spacing: 6) {
                        Text(perm.service.criticalityLabel)
                            .font(.caption2)
                            .foregroundStyle(.secondary)

                        if let date = perm.lastModified {
                            Text("· \(date.formatted(.relative(presentation: .named)))")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }

                        Text("· \(perm.source.rawValue)")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }

                Spacer()

                // Status
                authBadge(perm.authValue)

                // Open in settings button
                if perm.service.settingsSection != nil {
                    Button {
                        onOpenSettings(perm.service)
                    } label: {
                        Image(systemName: "gear")
                            .font(.caption)
                    }
                    .buttonStyle(.borderless)
                    .help("Open in System Settings")
                }
            }

            // Recommendation
            HStack(alignment: .top, spacing: 4) {
                Image(systemName: perm.authValue == .allowed ? "exclamationmark.triangle.fill" : "lightbulb.fill")
                    .font(.caption2)
                    .foregroundStyle(perm.authValue == .allowed ? .orange : .yellow)
                Text(perm.service.recommendation)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.leading, 30)
        }
        .padding(.vertical, 5)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(perm.authValue == .allowed ? Color.red.opacity(0.03) : Color.clear)
        )
    }

    private func authBadge(_ auth: PermissionEntry.AuthValue) -> some View {
        HStack(spacing: 3) {
            Image(systemName: auth.symbolName)
                .font(.caption)
            Text(auth.description)
                .font(.caption)
        }
        .foregroundStyle(authColor(auth))
    }

    private func authColor(_ auth: PermissionEntry.AuthValue) -> Color {
        switch auth {
        case .allowed: return .green
        case .denied:  return .red
        case .limited: return .orange
        case .unknown: return .gray
        }
    }

    // MARK: - Empty State

    private var noPermissionsView: some View {
        VStack(spacing: 8) {
            Image(systemName: "checkmark.shield")
                .font(.largeTitle)
                .foregroundStyle(.green)
            Text("No special permissions")
                .font(.headline)
            Text("This app has no TCC permission records.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }
}
