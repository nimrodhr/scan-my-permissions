// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "Scan my Permissions",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "Scan my Permissions",
            path: "Sources/PermissionScanner",
            linkerSettings: [
                .linkedLibrary("sqlite3"),
                .unsafeFlags([
                    "-Xlinker", "-sectcreate",
                    "-Xlinker", "__TEXT",
                    "-Xlinker", "__info_plist",
                    "-Xlinker", "Resources/Info.plist"
                ])
            ]
        )
    ]
)
