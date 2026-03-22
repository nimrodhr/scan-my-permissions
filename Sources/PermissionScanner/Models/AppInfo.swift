import AppKit
import Foundation

/// A discovered application with its metadata, permissions, and risk assessment.
struct AppInfo: Identifiable, Hashable {
    /// Bundle identifier (primary key for cross-referencing TCC).
    let id: String
    let displayName: String
    let version: String
    let path: URL
    let icon: NSImage?

    /// Permissions populated after TCC cross-reference.
    var permissions: [PermissionEntry] = []

    /// Computed risk score and level.
    var riskScore: Int = 0
    var riskLevel: RiskLevel = .none

    // MARK: - Hashable (by bundle ID only)
    // Equatable/Hashable intentionally compare only `id` (bundle identifier).
    // This enables deduplication by bundle ID during app discovery. Mutable fields
    // (permissions, riskScore, riskLevel) are populated after dedup and are not
    // part of identity semantics.

    static func == (lhs: AppInfo, rhs: AppInfo) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    // MARK: - Convenience

    /// Number of permissions that are currently allowed.
    var allowedPermissionCount: Int {
        permissions.filter { $0.authValue == .allowed }.count
    }

    /// Set of all permission service types for this app.
    /// Recomputed on each access; acceptable because the typical app count is
    /// ~200-300 and permissions per app are in the single digits.
    var permissionServiceSet: Set<TCCServiceKind> {
        Set(permissions.map(\.service))
    }

    /// All unique service kinds this app has any record for.
    var serviceKinds: [TCCServiceKind] {
        permissionServiceSet.sorted { $0.riskWeight > $1.riskWeight }
    }
}
