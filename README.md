# Scan my Permissions

A macOS utility that discovers which apps have access to your Camera, Microphone, Screen Recording, Full Disk Access, Contacts, Location, and other sensitive permissions — by reading the macOS TCC (Transparency, Consent, and Control) databases.

## Features

- **Permission Discovery** — Reads both user and system TCC databases to show every permission granted or denied to every app.
- **Risk Scoring** — Each app receives a risk score based on the sensitivity and number of its allowed permissions, with color-coded risk levels (Low, Moderate, Elevated, High, Critical).
- **Recommendations** — Per-permission security recommendations help you decide which permissions to review or revoke.
- **App Details** — View bundle ID, version, and file path for each discovered application. Reveal any app in Finder with one click.
- **Export** — Export scan results as CSV or HTML reports with timestamped filenames. Reports include computer name, user, and macOS version.
- **Fully Local** — No network connections, no telemetry, no cloud services. All data stays on your Mac.

## Requirements

- macOS 14.0 (Sonoma) or later
- Full Disk Access permission (to read TCC databases)

## Building

Scan my Permissions is a Swift Package Manager project. Open it in Xcode 15+ or build from the command line:

```bash
swift build
```

To run:

```bash
swift run "Scan my Permissions"
```

Or open the package in Xcode and run the `Scan my Permissions` scheme.

## Granting Full Disk Access

The app needs Full Disk Access to read the macOS privacy database (`TCC.db`). Without it, no permission data can be shown.

1. Open **System Settings** > **Privacy & Security** > **Full Disk Access**
2. Click the **+** button and add Scan my Permissions (or toggle it on if already listed)
3. Return to the app and click **Start Scanning**

## How Risk Scoring Works

Each TCC permission type has a weight based on sensitivity:

| Weight | Permissions |
|--------|------------|
| 10 | Full Disk Access, Screen Recording |
| 8 | Accessibility, Input Monitoring |
| 6 | Camera, Microphone |
| 4 | Automation, Admin Files, Local Network |
| 2 | Contacts, Calendar, Photos, Reminders, Bluetooth, Location, etc. |

- **Allowed** permissions contribute their full weight
- **Limited** permissions contribute half weight
- **Denied** permissions contribute nothing
- **Bonus**: +10 if Screen Recording + Accessibility + Input Monitoring are all allowed (surveillance risk); +5 for Full Disk Access

Score ranges: 0 = None, 1-5 = Low, 6-15 = Moderate, 16-25 = Elevated, 26-40 = High, 41+ = Critical

## Project Structure

```
Sources/PermissionScanner/
├── App/           — App entry point, scene definition, dock icon
├── Models/        — Data types (AppInfo, PermissionEntry, RiskLevel, TCCServiceKind)
├── Services/      — App discovery, TCC database reading, export, risk scoring
├── ViewModels/    — ScannerViewModel (central @Observable view model)
└── Views/         — SwiftUI views (welcome, content, detail, export, etc.)
```

## Privacy

Scan my Permissions is fully local and private. It makes no network connections, collects no telemetry, and sends no data anywhere. The only files it reads are the macOS TCC databases and application bundles in standard directories.

## License

All rights reserved.
