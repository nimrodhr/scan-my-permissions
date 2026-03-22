import Foundation

/// Computes a risk score for each app based on its granted permissions.
final class RiskScoringEngine: RiskScoring {

    /// Bonus applied when screen capture + accessibility + input monitoring are all allowed.
    private let surveillanceTrifectaBonus = 10
    /// Bonus applied when full disk access is allowed.
    private let fullDiskAccessBonus = 5

    /// Score an app and return updated score + level.
    func score(app: AppInfo) -> (score: Int, level: RiskLevel) {
        var total = 0
        var allowedServices: Set<TCCServiceKind> = []

        for permission in app.permissions {
            switch permission.authValue {
            case .allowed:
                total += permission.service.riskWeight
                allowedServices.insert(permission.service)
            case .limited:
                total += permission.service.riskWeight / 2
                // Limited permissions contribute partial score but are NOT considered
                // "allowed" for combo bonus purposes (surveillance trifecta, FDA).
            case .denied, .unknown:
                break // no contribution
            }
        }

        // Combo bonus: surveillance trifecta
        if allowedServices.contains(.screenCapture)
            && allowedServices.contains(.accessibility)
            && allowedServices.contains(.inputMonitoring) {
            total += surveillanceTrifectaBonus
        }

        // FDA bonus
        if allowedServices.contains(.fullDiskAccess) {
            total += fullDiskAccessBonus
        }

        let level = RiskLevel.from(score: total)
        return (total, level)
    }

    /// Score all apps in place, mutating their riskScore and riskLevel.
    func scoreAll(_ apps: inout [AppInfo]) {
        for i in apps.indices {
            let result = score(app: apps[i])
            apps[i].riskScore = result.score
            apps[i].riskLevel = result.level
        }
    }
}
