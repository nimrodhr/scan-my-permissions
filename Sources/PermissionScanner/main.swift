import AppKit

// SwiftPM executable targets produce a bare binary, not an .app bundle.
// macOS won't show a window or dock icon for such processes unless we
// explicitly set the activation policy to .regular before SwiftUI starts.
NSApplication.shared.setActivationPolicy(.regular)

// Set a programmatic app icon for Dock, Menu Bar, and Stage Manager.
AppIconGenerator.setAppIcon()

PermissionScannerApp.main()
