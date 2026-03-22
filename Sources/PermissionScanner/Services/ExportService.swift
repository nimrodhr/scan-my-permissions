import AppKit
import Foundation
import UniformTypeIdentifiers

/// Exports scan results as CSV or HTML files.
final class ExportService {

    // MARK: - CSV

    func generateCSV(from apps: [AppInfo], redactPII: Bool = false) -> String {
        var lines: [String] = []

        let computerName = redactPII ? "[Redacted]" : (Host.current().localizedName ?? "Unknown")
        let userName = redactPII ? "[Redacted]" : NSFullUserName()

        // User and computer details header
        lines.append("# Scan my Permissions Report")
        lines.append("# Generated: \(ISO8601DateFormatter().string(from: Date()))")
        lines.append("# Computer: \(computerName)")
        lines.append("# User: \(userName)")
        lines.append("# macOS: \(ProcessInfo.processInfo.operatingSystemVersionString)")
        lines.append("#")
        lines.append("App Name,Bundle ID,Version,Path,Permission,Status,Risk Score,Risk Level")

        for app in apps.sorted(by: { $0.riskScore > $1.riskScore }) {
            if app.permissions.isEmpty {
                lines.append(csvRow(app: app, permission: nil, status: nil))
            } else {
                for perm in app.permissions {
                    lines.append(csvRow(app: app, permission: perm.service.displayName, status: perm.authValue.description))
                }
            }
        }

        return lines.joined(separator: "\n")
    }

    // MARK: - HTML

    func generateHTML(from apps: [AppInfo], redactPII: Bool = false) -> String {
        let sorted = apps.sorted { $0.riskScore > $1.riskScore }
        let timestamp = ISO8601DateFormatter().string(from: Date())
        let computerName = redactPII ? "[Redacted]" : (Host.current().localizedName ?? "Unknown")
        let userName = redactPII ? "[Redacted]" : NSFullUserName()

        // Summary counts
        let critical = sorted.filter { $0.riskLevel == .critical }.count
        let high     = sorted.filter { $0.riskLevel == .high }.count
        let elevated = sorted.filter { $0.riskLevel == .elevated }.count
        let moderate = sorted.filter { $0.riskLevel == .moderate }.count
        let low      = sorted.filter { $0.riskLevel == .low || $0.riskLevel == .none }.count

        var rows = ""
        for app in sorted {
            let perms = app.permissions.map { p in
                let cssClass: String
                switch p.authValue {
                case .allowed: cssClass = "allowed"
                case .limited: cssClass = "limited"
                case .denied:  cssClass = "denied"
                case .unknown: cssClass = "denied"
                }
                return "<span class=\"perm \(cssClass)\">\(p.service.displayName): \(escapeHTML(p.authValue.description))</span>"
            }.joined(separator: " ")

            rows += """
            <tr>
                <td>\(escapeHTML(app.displayName))</td>
                <td class="mono">\(escapeHTML(app.id))</td>
                <td>\(escapeHTML(app.version))</td>
                <td>\(perms.isEmpty ? "–" : perms)</td>
                <td>\(app.riskScore)</td>
                <td><span class="badge \(app.riskLevel.displayName.lowercased())">\(app.riskLevel.emoji) \(app.riskLevel.displayName)</span></td>
            </tr>
            """
        }

        // MARK: - HTML Template
        return """
        <!DOCTYPE html>
        <html lang="en">
        <head>
            <meta charset="UTF-8">
            <title>Scan my Permissions Report</title>
            <style>
                * { margin: 0; padding: 0; box-sizing: border-box; }
                body { font-family: -apple-system, BlinkMacSystemFont, sans-serif; padding: 24px; background: #fafafa; color: #1a1a1a; }
                h1 { font-size: 22px; margin-bottom: 4px; }
                .meta { color: #666; font-size: 13px; margin-bottom: 16px; }
                .summary { display: flex; gap: 12px; margin-bottom: 20px; }
                .summary .chip { padding: 4px 10px; border-radius: 12px; font-size: 13px; font-weight: 600; }
                .chip.critical { background: #f3e8ff; color: #7c3aed; }
                .chip.high { background: #fee2e2; color: #dc2626; }
                .chip.elevated { background: #fff7ed; color: #ea580c; }
                .chip.moderate { background: #fefce8; color: #ca8a04; }
                .chip.low, .chip.none { background: #f0fdf4; color: #16a34a; }
                table { width: 100%; border-collapse: collapse; background: white; border-radius: 8px; overflow: hidden; box-shadow: 0 1px 3px rgba(0,0,0,0.1); }
                th { background: #f8f8f8; text-align: left; padding: 10px 12px; font-size: 12px; text-transform: uppercase; color: #666; border-bottom: 1px solid #eee; }
                td { padding: 8px 12px; border-bottom: 1px solid #f0f0f0; font-size: 13px; vertical-align: top; }
                tr:last-child td { border-bottom: none; }
                .mono { font-family: 'SF Mono', Menlo, monospace; font-size: 11px; color: #666; }
                .perm { display: inline-block; padding: 2px 6px; border-radius: 4px; font-size: 11px; margin: 1px 2px; }
                .perm.allowed { background: #dcfce7; color: #166534; }
                .perm.denied { background: #fee2e2; color: #991b1b; }
                .perm.limited { background: #fff7ed; color: #9a3412; }
                .badge { padding: 2px 8px; border-radius: 10px; font-size: 11px; font-weight: 600; }
                .badge.critical { background: #f3e8ff; color: #7c3aed; }
                .badge.high { background: #fee2e2; color: #dc2626; }
                .badge.elevated { background: #fff7ed; color: #ea580c; }
                .badge.moderate { background: #fefce8; color: #ca8a04; }
                .badge.low, .badge.none { background: #f0fdf4; color: #16a34a; }
                .footer { margin-top: 16px; font-size: 11px; color: #999; }
            </style>
        </head>
        <body>
            <h1>Scan my Permissions Report</h1>
            <p class="meta">Generated \(timestamp) · All analysis performed locally</p>
            <p class="meta">Computer: \(escapeHTML(computerName)) · User: \(escapeHTML(userName)) · macOS \(escapeHTML(ProcessInfo.processInfo.operatingSystemVersionString))</p>
            <div class="summary">
                <span class="chip critical">\(critical) Critical</span>
                <span class="chip high">\(high) High</span>
                <span class="chip elevated">\(elevated) Elevated</span>
                <span class="chip moderate">\(moderate) Moderate</span>
                <span class="chip low">\(low) Low / None</span>
            </div>
            <table>
                <thead>
                    <tr><th>App</th><th>Bundle ID</th><th>Version</th><th>Permissions</th><th>Score</th><th>Risk</th></tr>
                </thead>
                <tbody>
                    \(rows)
                </tbody>
            </table>
            <p class="footer">Scan my Permissions v0.1.0 · Data from macOS TCC databases · No data was transmitted</p>
        </body>
        </html>
        """
    }

    // MARK: - Save

    func saveWithPanel(content: String, defaultName: String, fileType: UTType) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = defaultName
        panel.allowedContentTypes = [fileType]
        panel.canCreateDirectories = true

        // Default to Downloads folder
        if let downloadsURL = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first {
            panel.directoryURL = downloadsURL
        }

        guard panel.runModal() == .OK, let url = panel.url else { return }

        do {
            try content.write(to: url, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes(
                [.posixPermissions: 0o600],
                ofItemAtPath: url.path
            )
        } catch {
            let alert = NSAlert(error: error)
            alert.runModal()
        }
    }

    // MARK: - Helpers

    private func csvRow(app: AppInfo, permission: String?, status: String?) -> String {
        let fields = [
            escapeCSV(app.displayName),
            escapeCSV(app.id),
            escapeCSV(app.version),
            escapeCSV(app.path.path),
            escapeCSV(permission ?? "–"),
            escapeCSV(status ?? "–"),
            "\(app.riskScore)",
            app.riskLevel.displayName
        ]
        return fields.joined(separator: ",")
    }

    private func escapeCSV(_ value: String) -> String {
        var v = value
        // Neutralize CSV formula injection — prefix dangerous leading characters
        if let first = v.first, "=+-@\t\r".contains(first) {
            v = "'" + v
        }
        if v.contains(",") || v.contains("\"") || v.contains("\n") {
            return "\"\(v.replacingOccurrences(of: "\"", with: "\"\""))\""
        }
        return v
    }

    private func escapeHTML(_ value: String) -> String {
        value
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&#x27;")
    }
}
