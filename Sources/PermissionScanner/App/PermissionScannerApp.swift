import SwiftUI

struct PermissionScannerApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate
    @State private var viewModel = ScannerViewModel()

    var body: some Scene {
        Window("Scan my Permissions", id: "main") {
            ContentView()
                .environment(viewModel)
        }
        .defaultSize(width: 920, height: 860)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Re-apply icon after launch so Stage Manager picks it up
        AppIconGenerator.setAppIcon()
    }
}
