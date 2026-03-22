import SwiftUI

/// A row in the app list showing icon, name, permission count, and risk badge.
struct AppRowView: View {
    let app: AppInfo

    var body: some View {
        HStack(spacing: 10) {
            // App icon
            if let icon = app.icon {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 28, height: 28)
            } else {
                Image(systemName: "app")
                    .resizable()
                    .frame(width: 28, height: 28)
                    .foregroundStyle(.secondary)
            }

            // Name and bundle ID
            VStack(alignment: .leading, spacing: 1) {
                Text(app.displayName)
                    .font(.body)
                    .lineLimit(1)

                if !app.permissions.isEmpty {
                    Text("\(app.permissions.count) permission\(app.permissions.count == 1 ? "" : "s")")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            // Risk badge
            if app.riskLevel != .none {
                RiskBadgeView(level: app.riskLevel)
            }
        }
        .padding(.vertical, 3)
    }
}
