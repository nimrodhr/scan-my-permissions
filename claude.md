# Scan my Permissions - Claude Code Guidelines

## Project Overview
Scan my Permissions is a macOS utility that reads the TCC (Transparency, Consent, and Control) databases to show users which apps have been granted sensitive permissions like Camera, Microphone, Screen Recording, Full Disk Access, and more. It runs fully locally with no network access.

## Architecture
- **SwiftPM executable target** (not an .app bundle) — uses `main.swift` to set activation policy before launching SwiftUI.
- **macOS 14+ (Sonoma)** minimum deployment target.
- **Swift 5.10**, `swift-tools-version: 5.10`.
- **No external dependencies** — only system frameworks (SwiftUI, AppKit, Foundation, SQLite3).

## Project Structure
```
Sources/PermissionScanner/
├── App/
│   ├── main.swift                  # Entry point, sets activation policy & icon
│   ├── PermissionScannerApp.swift  # SwiftUI App scene definition
│   └── AppIconGenerator.swift      # Programmatic dock icon
├── Models/
│   ├── AppInfo.swift               # Discovered app with metadata & permissions
│   ├── PermissionEntry.swift       # Single TCC permission record
│   ├── RiskLevel.swift             # Risk classification enum
│   └── TCCServiceKind.swift        # TCC service identifier mapping
├── Services/
│   ├── AppDiscoveryService.swift   # Scans /Applications for .app bundles
│   ├── ExportService.swift         # CSV and HTML export generation
│   ├── RiskScoringEngine.swift     # Computes risk scores from permissions
│   └── TCCDatabaseReader.swift     # SQLite3 reader for TCC.db files
├── ViewModels/
│   └── ScannerViewModel.swift      # Central @Observable view model
└── Views/
    ├── AppRowView.swift            # Sidebar row for each app
    ├── ContentView.swift           # Main split view with toolbar
    ├── ExportSheet.swift           # Export menu (CSV/HTML)
    ├── PermissionDetailView.swift  # Detail panel with app info & permissions
    ├── RiskBadgeView.swift         # Colored risk level capsule
    └── WelcomeView.swift           # First-launch FDA guidance screen
```

## Code Style
- **Naming**: PascalCase for types, camelCase for properties/methods.
- **State**: Use `@Observable` (Observation framework) for view models, `@State private var` for local SwiftUI state.
- **No Combine**: Use Swift async/await instead.
- **Architecture**: Single `@Observable` view model (`ScannerViewModel`) drives the UI. Services are plain classes.
- **Indentation**: 4 spaces.
- **Comments**: MARK sections for logical grouping, doc comments on public types.

## Key Patterns
- The app uses `Window` (not `WindowGroup`) to avoid tab bar menu items.
- `NSApplication.shared.setActivationPolicy(.regular)` is called before `App.main()` since this is a SwiftPM binary.
- TCC databases are read via raw SQLite3 C API (linked via `linkerSettings`).
- Risk scoring: each `TCCServiceKind` has a `riskWeight`; allowed permissions contribute full weight, limited half, denied zero. Combo bonuses for surveillance trifecta and FDA.

## Important Notes
- Full Disk Access is required to read `~/Library/Application Support/com.apple.TCC/TCC.db`.
- The app never makes network connections. All data stays local.
- Export defaults to the Downloads folder with timestamped filenames.
- Bundle identifier: `com.nimrod.permissionscanner`.
