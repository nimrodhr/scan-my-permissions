import Foundation

/// Protocol for discovering installed applications.
protocol AppDiscovering {
    func discoverApps() -> [AppInfo]
}

/// Protocol for reading TCC databases.
protocol TCCDatabaseReading {
    func canAccess(path: String) -> Bool
    func readAllPermissions() -> (entries: [PermissionEntry], userDBAccessible: Bool, systemDBAccessible: Bool, userError: String?, systemError: String?)
}

/// Protocol for computing risk scores.
protocol RiskScoring {
    func score(app: AppInfo) -> (score: Int, level: RiskLevel)
    func scoreAll(_ apps: inout [AppInfo])
}
