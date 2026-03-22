import AppKit
import Foundation

/// Discovers installed applications by scanning standard macOS app directories.
final class AppDiscoveryService: AppDiscovering {

    /// Directories to scan for .app bundles.
    private let searchPaths: [String] = [
        "/Applications",
        "/System/Applications",
        NSHomeDirectory() + "/Applications"
    ]

    /// Discover all installed apps and return their metadata.
    func discoverApps() -> [AppInfo] {
        var apps: [String: AppInfo] = [:]  // keyed by bundle ID to deduplicate
        let fm = FileManager.default

        for basePath in searchPaths {
            guard let contents = try? fm.contentsOfDirectory(
                at: URL(fileURLWithPath: basePath),
                includingPropertiesForKeys: nil,
                options: [.skipsHiddenFiles]
            ) else { continue }

            for url in contents {
                // Recurse one level for /Applications/Utilities etc.
                if url.hasDirectoryPath && url.pathExtension != "app" {
                    if let subContents = try? fm.contentsOfDirectory(
                        at: url,
                        includingPropertiesForKeys: nil,
                        options: [.skipsHiddenFiles]
                    ) {
                        for subURL in subContents where subURL.pathExtension == "app" {
                            if let app = appInfo(from: subURL) {
                                apps[app.id] = app
                            }
                        }
                    }
                }

                guard url.pathExtension == "app" else { continue }
                if let app = appInfo(from: url) {
                    apps[app.id] = app
                }
            }
        }

        return Array(apps.values).sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
    }

    // MARK: - Private

    private func appInfo(from url: URL) -> AppInfo? {
        guard let bundle = Bundle(url: url) else { return nil }
        guard let bundleID = bundle.bundleIdentifier, !bundleID.isEmpty else { return nil }

        let displayName = bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
            ?? bundle.object(forInfoDictionaryKey: "CFBundleName") as? String
            ?? url.deletingPathExtension().lastPathComponent

        let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"

        let icon: NSImage
        if let copied = NSWorkspace.shared.icon(forFile: url.path).copy() as? NSImage {
            copied.size = NSSize(width: 32, height: 32)
            icon = copied
        } else {
            icon = NSImage(systemSymbolName: "app.dashed", accessibilityDescription: nil) ?? NSImage()
        }

        return AppInfo(
            id: bundleID,
            displayName: displayName,
            version: version,
            path: url,
            icon: icon
        )
    }
}
