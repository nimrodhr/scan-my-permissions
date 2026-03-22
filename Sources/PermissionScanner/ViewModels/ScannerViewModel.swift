import AppKit
import Foundation
import SwiftUI
import UniformTypeIdentifiers

/// Central view model that orchestrates scanning and drives the UI.
@Observable
final class ScannerViewModel {

    // MARK: - State

    var apps: [AppInfo] = []
    var selectedAppID: String? = nil
    var searchText: String = ""
    var filterLevels: Set<RiskLevel> = []
    var filterPermissions: Set<TCCServiceKind> = []
    var isScanning: Bool = false
    var hasFullDiskAccess: Bool = false
    var lastScanDate: Date? = nil
    var scanError: String? = nil
    var dbWarning: String? = nil
    var showWelcome: Bool = true
    var redactPII: Bool = false

    // MARK: - Computed

    var filteredApps: [AppInfo] {
        var result = apps

        if !searchText.isEmpty {
            let query = searchText.lowercased()
            result = result.filter {
                $0.displayName.lowercased().contains(query)
                || $0.id.lowercased().contains(query)
            }
        }

        if !filterLevels.isEmpty {
            result = result.filter { filterLevels.contains($0.riskLevel) }
        }

        if !filterPermissions.isEmpty {
            result = result.filter { app in
                !filterPermissions.isDisjoint(with: app.permissionServiceSet)
            }
        }

        return result
    }

    /// All permission types that appear across scanned apps, sorted by display name.
    var availablePermissions: [TCCServiceKind] {
        let services = Set(apps.flatMap { $0.permissions.map(\.service) })
        return services.sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
    }

    var selectedApp: AppInfo? {
        guard let id = selectedAppID else { return nil }
        return apps.first { $0.id == id }
    }

    var summary: ScanSummary {
        var counts: [RiskLevel: Int] = [:]
        var withPerms = 0
        for app in apps {
            counts[app.riskLevel, default: 0] += 1
            if !app.permissions.isEmpty { withPerms += 1 }
        }
        return ScanSummary(
            total: apps.count,
            withPermissions: withPerms,
            critical: counts[.critical, default: 0],
            high: counts[.high, default: 0],
            elevated: counts[.elevated, default: 0],
            moderate: counts[.moderate, default: 0],
            low: counts[.low, default: 0],
            none: counts[.none, default: 0]
        )
    }

    // MARK: - Dependencies

    private let appDiscovery = AppDiscoveryService()
    private let tccReader = TCCDatabaseReader()
    private let riskEngine = RiskScoringEngine()
    let exportService = ExportService()

    // MARK: - Actions

    @MainActor
    func scan() async {
        isScanning = true
        scanError = nil
        dbWarning = nil

        hasFullDiskAccess = await checkFDAAsync()
        var discovered = await discoverAppsAsync()
        let (entries, userOK, systemOK, systemErr) = await readTCCEntriesAsync()

        validateDatabaseAccess(userOK: userOK, systemOK: systemOK, systemErr: systemErr)
        crossReferencePermissions(discovered: &discovered, entries: entries)
        appendOrphanApps(discovered: &discovered, entries: entries)

        riskEngine.scoreAll(&discovered)
        sortByRisk(&discovered)

        apps = discovered
        lastScanDate = Date()
        isScanning = false
    }

    // MARK: - Scan Steps (Private)

    private func checkFDAAsync() async -> Bool {
        await Task.detached { [tccReader] in
            tccReader.canAccess(path: TCCDatabaseReader.userDatabasePath)
        }.value
    }

    private func discoverAppsAsync() async -> [AppInfo] {
        await Task.detached { [appDiscovery] in
            appDiscovery.discoverApps()
        }.value
    }

    private func readTCCEntriesAsync() async -> (entries: [PermissionEntry], userOK: Bool, systemOK: Bool, systemErr: String?) {
        let (entries, userOK, systemOK, _, systemErr) = await Task.detached { [tccReader] in
            tccReader.readAllPermissions()
        }.value
        return (entries, userOK, systemOK, systemErr)
    }

    private func validateDatabaseAccess(userOK: Bool, systemOK: Bool, systemErr: String?) {
        if !userOK && !hasFullDiskAccess {
            scanError = "Cannot read permissions database. Grant Full Disk Access to Scan my Permissions in System Settings → Privacy & Security."
        }
        if !systemOK && userOK {
            dbWarning = "System TCC database could not be read — results may be incomplete. \(systemErr ?? "")"
        }
    }

    private func crossReferencePermissions(discovered: inout [AppInfo], entries: [PermissionEntry]) {
        let permissionsByClient = Dictionary(grouping: entries, by: \.clientIdentifier)

        for i in discovered.indices {
            let bundleID = discovered[i].id
            let appPath = discovered[i].path.path

            var perms: [PermissionEntry] = []
            if let byID = permissionsByClient[bundleID] {
                perms.append(contentsOf: byID)
            }
            if let byPath = permissionsByClient[appPath] {
                perms.append(contentsOf: byPath)
            }
            discovered[i].permissions = perms
        }
    }

    private func appendOrphanApps(discovered: inout [AppInfo], entries: [PermissionEntry]) {
        let knownBundleIDs = Set(discovered.map(\.id))
        let orphanEntries = entries.filter {
            $0.clientType == .bundleID && !knownBundleIDs.contains($0.clientIdentifier)
        }
        let orphanByClient = Dictionary(grouping: orphanEntries, by: \.clientIdentifier)
        for (bundleID, perms) in orphanByClient {
            var orphanApp = AppInfo(
                id: bundleID,
                displayName: Self.displayName(from: bundleID),
                version: "–",
                path: URL(fileURLWithPath: "/"),
                icon: nil
            )
            orphanApp.permissions = perms
            discovered.append(orphanApp)
        }
    }

    private func sortByRisk(_ apps: inout [AppInfo]) {
        apps.sort {
            if $0.riskScore != $1.riskScore { return $0.riskScore > $1.riskScore }
            return $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending
        }
    }

    func exportCSV() {
        let csv = exportService.generateCSV(from: apps, redactPII: redactPII)
        let timestamp = Self.exportTimestamp
        exportService.saveWithPanel(content: csv, defaultName: "permission-scan-\(timestamp).csv", fileType: .commaSeparatedText)
    }

    func exportHTML() {
        let html = exportService.generateHTML(from: apps, redactPII: redactPII)
        let timestamp = Self.exportTimestamp
        exportService.saveWithPanel(content: html, defaultName: "permission-scan-\(timestamp).html", fileType: .html)
    }

    /// Derive a readable display name from a bundle identifier (for orphan apps).
    private static func displayName(from bundleID: String) -> String {
        let raw = bundleID.components(separatedBy: ".").last ?? bundleID
        let spaced = raw.replacingOccurrences(
            of: "([a-z])([A-Z])", with: "$1 $2", options: .regularExpression
        )
        return spaced.capitalized
    }

    /// Filename-safe timestamp for export files.
    private static var exportTimestamp: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        return formatter.string(from: Date())
    }

    func openSettings(for service: TCCServiceKind) {
        guard let section = service.settingsSection else {
            // Fall back to main Privacy pane
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security") {
                NSWorkspace.shared.open(url)
            }
            return
        }
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(section)") {
            NSWorkspace.shared.open(url)
        }
    }

    func openPrivacySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy") {
            NSWorkspace.shared.open(url)
        }
    }

    func openFullDiskAccessSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
            NSWorkspace.shared.open(url)
        }
    }

    /// Re-check FDA status (call when app becomes active after user visits Settings).
    /// Runs the SQLite check off the main thread to avoid blocking the UI.
    func checkFullDiskAccess() {
        Task.detached { [tccReader] in
            let result = tccReader.canAccess(path: TCCDatabaseReader.userDatabasePath)
            await MainActor.run { [weak self] in
                self?.hasFullDiskAccess = result
            }
        }
    }

    /// Dismiss the welcome screen and start scanning.
    @MainActor
    func dismissWelcomeAndScan() async {
        showWelcome = false
        await scan()
    }
}

// MARK: - Summary

struct ScanSummary {
    let total: Int
    let withPermissions: Int
    let critical: Int
    let high: Int
    let elevated: Int
    let moderate: Int
    let low: Int
    let none: Int
}
