import Foundation

/// A single TCC permission record read from a TCC.db database.
struct PermissionEntry: Identifiable, Hashable {
    let id = UUID()
    let service: TCCServiceKind
    let clientIdentifier: String      // bundle ID or absolute path
    let clientType: ClientType
    let authValue: AuthValue
    let lastModified: Date?
    let source: DatabaseSource

    // MARK: - Client Type

    enum ClientType: Int, Hashable {
        case bundleID = 0
        case absolutePath = 1
    }

    // MARK: - Auth Value

    enum AuthValue: Hashable, CustomStringConvertible {
        case denied
        case allowed
        case limited
        case unknown(Int)

        var description: String {
            switch self {
            case .denied:         return "Denied"
            case .allowed:        return "Allowed"
            case .limited:        return "Limited"
            case .unknown(let v): return "Unknown (\(v))"
            }
        }

        var symbolName: String {
            switch self {
            case .allowed:  return "checkmark.circle.fill"
            case .denied:   return "xmark.circle.fill"
            case .limited:  return "minus.circle.fill"
            case .unknown:  return "questionmark.circle.fill"
            }
        }

        var colorName: String {
            switch self {
            case .allowed:  return "green"
            case .denied:   return "red"
            case .limited:  return "orange"
            case .unknown:  return "gray"
            }
        }

        /// Create from raw TCC auth_value integer.
        init(rawInt: Int) {
            switch rawInt {
            case 0:  self = .denied
            case 2:  self = .allowed
            case 3:  self = .limited
            default: self = .unknown(rawInt)
            }
        }
    }

    // MARK: - Database Source

    enum DatabaseSource: String, Hashable {
        case user
        case system
    }
}
