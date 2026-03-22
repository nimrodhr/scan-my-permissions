import Foundation
import SQLite3

/// Reads TCC (Transparency, Consent, and Control) databases to extract permission entries.
/// Requires Full Disk Access to read the databases on macOS 14+.
final class TCCDatabaseReader: TCCDatabaseReading {

    enum ReadError: Error, LocalizedError {
        case cannotOpen(String)
        case queryFailed(String)

        var errorDescription: String? {
            switch self {
            case .cannotOpen(let path):
                return "Cannot open TCC database at \(path). Full Disk Access may be required."
            case .queryFailed(let detail):
                return "TCC query failed: \(detail)"
            }
        }
    }

    // MARK: - Database Paths

    static var userDatabasePath: String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return "\(home)/Library/Application Support/com.apple.TCC/TCC.db"
    }

    static let systemDatabasePath = "/Library/Application Support/com.apple.TCC/TCC.db"

    // MARK: - Public API

    /// Check if we can open a TCC database (tests FDA).
    func canAccess(path: String) -> Bool {
        var db: OpaquePointer?
        let result = sqlite3_open_v2(path, &db, SQLITE_OPEN_READONLY, nil)
        defer { sqlite3_close(db) }

        guard result == SQLITE_OK else { return false }

        // Also verify we can actually query the access table
        var stmt: OpaquePointer?
        let testQuery = "SELECT COUNT(*) FROM access LIMIT 1"
        let prepResult = sqlite3_prepare_v2(db, testQuery, -1, &stmt, nil)
        defer { sqlite3_finalize(stmt) }

        return prepResult == SQLITE_OK && sqlite3_step(stmt) == SQLITE_ROW
    }

    /// Read all permission entries from a TCC database file.
    func readPermissions(from path: String, source: PermissionEntry.DatabaseSource) throws -> [PermissionEntry] {
        var db: OpaquePointer?
        // Placed before guard so all exit paths are covered. sqlite3_close(nil) is a documented no-op.
        defer { sqlite3_close(db) }

        guard sqlite3_open_v2(path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
            let msg = db.map { String(cString: sqlite3_errmsg($0)) } ?? "unable to open database"
            throw ReadError.cannotOpen("\(path) — \(msg)")
        }

        let query = """
            SELECT service, client, client_type, auth_value, last_modified
            FROM access
            """

        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, query, -1, &stmt, nil) == SQLITE_OK else {
            let msg = String(cString: sqlite3_errmsg(db))
            throw ReadError.queryFailed(msg)
        }
        defer { sqlite3_finalize(stmt) }

        var entries: [PermissionEntry] = []

        while sqlite3_step(stmt) == SQLITE_ROW {
            let serviceStr = columnText(stmt, index: Column.service)
            let clientStr  = columnText(stmt, index: Column.client)
            let clientType = Int(sqlite3_column_int(stmt, Column.clientType))
            let authValue  = Int(sqlite3_column_int(stmt, Column.authValue))
            let lastMod    = columnOptionalDouble(stmt, index: Column.lastModified)

            // Skip unknown services we don't track
            guard let service = TCCServiceKind.from(serviceStr) else { continue }

            let entry = PermissionEntry(
                service: service,
                clientIdentifier: clientStr,
                clientType: PermissionEntry.ClientType(rawValue: clientType) ?? .bundleID,
                authValue: PermissionEntry.AuthValue(rawInt: authValue),
                lastModified: lastMod.map { Date(timeIntervalSince1970: $0) },
                source: source
            )
            entries.append(entry)
        }

        return entries
    }

    /// Read permissions from both user and system databases, merging results.
    func readAllPermissions() -> (entries: [PermissionEntry], userDBAccessible: Bool, systemDBAccessible: Bool, userError: String?, systemError: String?) {
        var allEntries: [PermissionEntry] = []
        var userOK = false
        var systemOK = false
        var userErr: String?
        var systemErr: String?

        do {
            let userEntries = try readPermissions(from: Self.userDatabasePath, source: .user)
            allEntries.append(contentsOf: userEntries)
            userOK = true
        } catch {
            userErr = error.localizedDescription
        }

        do {
            let systemEntries = try readPermissions(from: Self.systemDatabasePath, source: .system)
            allEntries.append(contentsOf: systemEntries)
            systemOK = true
        } catch {
            systemErr = error.localizedDescription
        }

        return (allEntries, userOK, systemOK, userErr, systemErr)
    }

    // MARK: - Column Indices (must match SELECT order)

    private enum Column {
        static let service: Int32 = 0
        static let client: Int32 = 1
        static let clientType: Int32 = 2
        static let authValue: Int32 = 3
        static let lastModified: Int32 = 4
    }

    // MARK: - Helpers

    private func columnText(_ stmt: OpaquePointer?, index: Int32) -> String {
        guard let cStr = sqlite3_column_text(stmt, index) else { return "" }
        return String(cString: cStr)
    }

    private func columnOptionalDouble(_ stmt: OpaquePointer?, index: Int32) -> Double? {
        if sqlite3_column_type(stmt, index) == SQLITE_NULL { return nil }
        return sqlite3_column_double(stmt, index)
    }
}
