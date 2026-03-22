import SwiftUI

/// App-level risk classification derived from cumulative permission scores.
enum RiskLevel: Int, Comparable, CaseIterable, Hashable {
    case none     = 0
    case low      = 1
    case moderate = 2
    case elevated = 3
    case high     = 4
    case critical = 5

    static func < (lhs: RiskLevel, rhs: RiskLevel) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var displayName: String {
        switch self {
        case .none:     return "None"
        case .low:      return "Low"
        case .moderate: return "Moderate"
        case .elevated: return "Elevated"
        case .high:     return "High"
        case .critical: return "Critical"
        }
    }

    var color: Color {
        switch self {
        case .none:     return .secondary
        case .low:      return .green
        case .moderate: return .yellow
        case .elevated: return .orange
        case .high:     return .red
        case .critical: return .purple
        }
    }

    var emoji: String {
        switch self {
        case .none:     return "⚪"
        case .low:      return "🟢"
        case .moderate: return "🟡"
        case .elevated: return "🟠"
        case .high:     return "🔴"
        case .critical: return "🟣"
        }
    }

    /// Map a numeric risk score to a level.
    static func from(score: Int) -> RiskLevel {
        switch score {
        case ...0:     return .none
        case 1...5:    return .low
        case 6...15:   return .moderate
        case 16...25:  return .elevated
        case 26...40:  return .high
        default:       return .critical
        }
    }
}
