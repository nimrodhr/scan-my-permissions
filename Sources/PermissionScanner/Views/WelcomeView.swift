import SwiftUI

/// Shown on first launch when Full Disk Access has not been granted.
/// Guides the user through enabling FDA so the app can read TCC databases.
struct WelcomeView: View {
    let hasFullDiskAccess: Bool
    let onOpenSettings: () -> Void
    let onContinue: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Spacer()

            // App icon
            Image(systemName: "shield.lefthalf.filled")
                .font(.system(size: 40))
                .foregroundStyle(.tint)

            // Title
            Text("Scan my Permissions")
                .font(.largeTitle.weight(.bold))

            // Description
            Text("Discover which apps have access to your camera, microphone, contacts, location, and more by reading the macOS privacy database.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 420)

            // FDA status section
            VStack(spacing: 10) {
                Divider()
                    .frame(maxWidth: 300)

                if hasFullDiskAccess {
                    // FDA already granted
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                            .font(.title3)
                        Text("Full Disk Access granted")
                            .font(.headline)
                    }

                    Button("Start Scanning") {
                        onContinue()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .help("Begin scanning for app permissions")
                } else {
                    // FDA not granted — explain and prompt
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                            .font(.title3)
                        Text("Full Disk Access Required")
                            .font(.headline)
                    }

                    Text("This app needs Full Disk Access to read the macOS privacy database (TCC.db). Without it, no permission data can be shown.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 400)

                    Text("macOS stores a record of every permission you have granted or denied to apps (like Camera, Microphone, or Screen Recording) in a protected database. Full Disk Access lets Scan my Permissions read this database so it can show you exactly what each app is allowed to do.")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 420)

                    stepsView

                    Button("Open System Settings") {
                        onOpenSettings()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .help("Open Full Disk Access in System Settings")

                    Button("Continue Without Full Access") {
                        onContinue()
                    }
                    .buttonStyle(.plain)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .help("Skip Full Disk Access and scan with limited results")
                }
            }

            // Privacy disclaimer
            Divider()
                .frame(maxWidth: 300)

            HStack(spacing: 10) {
                Image(systemName: "lock.shield.fill")
                    .foregroundStyle(.green)
                    .font(.system(size: 20))
                Text("Fully local & private — no data ever leaves your Mac. No network connections, no telemetry, no cloud services.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: 420)

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 40)
        .padding(.vertical, 16)
    }

    // MARK: - Steps

    private var stepsView: some View {
        VStack(alignment: .leading, spacing: 6) {
            stepRow(number: 1, text: "Click \"Open System Settings\" below")
            stepRow(number: 2, text: "Find **Scan my Permissions** in the list")
            stepRow(number: 3, text: "Toggle it **on**, then return here")
        }
        .padding(12)
        .background(.quaternary.opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func stepRow(number: Int, text: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text("\(number)")
                .font(.caption.weight(.bold))
                .frame(width: 20, height: 20)
                .background(Circle().fill(.tint.opacity(0.15)))
                .foregroundStyle(.tint)

            Text(text)
                .font(.callout)
        }
    }
}
