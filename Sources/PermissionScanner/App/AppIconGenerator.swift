import AppKit
import CoreServices
import os

/// Generates and sets a programmatic app icon for use in the Dock, Menu Bar, and Stage Manager.
/// This is necessary because SwiftPM executable targets don't support asset catalogs natively.
enum AppIconGenerator {

    private static let logger = Logger(subsystem: AppConstants.bundleIdentifier, category: "AppIcon")

    /// Creates and returns the shield-style icon image at the given size.
    private static func renderIcon(size: CGFloat) -> NSImage {
        NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            // Background rounded rect (macOS icon shape)
            let bgRect = rect.insetBy(dx: size * 0.047, dy: size * 0.047)
            let bgPath = NSBezierPath(roundedRect: bgRect, xRadius: size * 0.1875, yRadius: size * 0.1875)

            // Blue gradient background
            let gradient = NSGradient(
                starting: NSColor(calibratedRed: 0.15, green: 0.45, blue: 0.95, alpha: 1.0),
                ending: NSColor(calibratedRed: 0.30, green: 0.20, blue: 0.80, alpha: 1.0)
            )
            gradient?.draw(in: bgPath, angle: -45)

            // Draw a white shield shape manually for reliable rendering
            let cx = rect.midX
            let scale = size / 512.0
            let shieldTop = rect.midY + 120 * scale
            let shieldBottom = rect.midY - 130 * scale
            let shieldWidth = 110 * scale

            let shieldPath = NSBezierPath()
            shieldPath.move(to: NSPoint(x: cx, y: shieldTop))
            shieldPath.line(to: NSPoint(x: cx + shieldWidth, y: shieldTop - 35 * scale))
            shieldPath.line(to: NSPoint(x: cx + shieldWidth, y: rect.midY - 10 * scale))
            shieldPath.curve(to: NSPoint(x: cx, y: shieldBottom),
                            controlPoint1: NSPoint(x: cx + shieldWidth, y: shieldBottom + 50 * scale),
                            controlPoint2: NSPoint(x: cx + 30 * scale, y: shieldBottom))
            shieldPath.curve(to: NSPoint(x: cx - shieldWidth, y: rect.midY - 10 * scale),
                            controlPoint1: NSPoint(x: cx - 30 * scale, y: shieldBottom),
                            controlPoint2: NSPoint(x: cx - shieldWidth, y: shieldBottom + 50 * scale))
            shieldPath.line(to: NSPoint(x: cx - shieldWidth, y: shieldTop - 35 * scale))
            shieldPath.close()

            NSColor.white.withAlphaComponent(0.95).setFill()
            shieldPath.fill()

            // Draw a checkmark inside the shield
            let checkPath = NSBezierPath()
            checkPath.lineWidth = 22 * scale
            checkPath.lineCapStyle = .round
            checkPath.lineJoinStyle = .round
            checkPath.move(to: NSPoint(x: cx - 50 * scale, y: rect.midY - 5 * scale))
            checkPath.line(to: NSPoint(x: cx - 10 * scale, y: rect.midY - 45 * scale))
            checkPath.line(to: NSPoint(x: cx + 55 * scale, y: rect.midY + 40 * scale))

            NSColor(calibratedRed: 0.15, green: 0.45, blue: 0.95, alpha: 1.0).setStroke()
            checkPath.stroke()

            return true
        }
    }

    /// Generates a multi-resolution .icns file and writes it to disk.
    /// Returns the file URL, or nil on failure.
    private static func generateICNS() -> URL? {
        let sizes: [CGFloat] = [16, 32, 64, 128, 256, 512, 1024]
        let icon = NSImage()

        for size in sizes {
            guard let rep = NSBitmapImageRep(
                bitmapDataPlanes: nil,
                pixelsWide: Int(size),
                pixelsHigh: Int(size),
                bitsPerSample: 8,
                samplesPerPixel: 4,
                hasAlpha: true,
                isPlanar: false,
                colorSpaceName: .deviceRGB,
                bytesPerRow: 0,
                bitsPerPixel: 0
            ) else {
                logger.error("Failed to create bitmap rep for size \(size)")
                continue
            }
            rep.size = NSSize(width: size, height: size)

            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

            let rendered = renderIcon(size: size)
            rendered.draw(in: NSRect(origin: .zero, size: NSSize(width: size, height: size)))

            NSGraphicsContext.restoreGraphicsState()
            icon.addRepresentation(rep)
        }

        guard let tiffData = icon.tiffRepresentation else { return nil }

        // Write as .icns using sips (built into macOS)
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let iconDir = appSupport.appendingPathComponent(AppConstants.bundleIdentifier, isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: iconDir, withIntermediateDirectories: true)
        } catch {
            logger.error("Failed to create icon directory: \(error.localizedDescription)")
            return nil
        }

        let tiffURL = iconDir.appendingPathComponent("AppIcon.tiff")
        let icnsURL = iconDir.appendingPathComponent("AppIcon.icns")

        do {
            try tiffData.write(to: tiffURL)
        } catch {
            logger.error("Failed to write TIFF: \(error.localizedDescription)")
            return nil
        }

        // Use sips to convert TIFF → ICNS
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/sips")
        process.arguments = ["-s", "format", "icns", tiffURL.path, "--out", icnsURL.path]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            logger.error("Failed to run sips: \(error.localizedDescription)")
            return nil
        }
        process.waitUntilExit()

        // Clean up temp tiff
        try? FileManager.default.removeItem(at: tiffURL)

        return process.terminationStatus == 0 ? icnsURL : nil
    }

    /// Creates a minimal .app bundle wrapper around the running executable
    /// so that Stage Manager and Mission Control can find the icon.
    private static func registerAppBundle(icnsURL: URL) {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let wrapperDir = appSupport.appendingPathComponent(AppConstants.bundleIdentifier, isDirectory: true)
        let bundlePath = wrapperDir.appendingPathComponent("Scan my Permissions.app", isDirectory: true)
        let contentsPath = bundlePath.appendingPathComponent("Contents", isDirectory: true)
        let resourcesPath = contentsPath.appendingPathComponent("Resources", isDirectory: true)
        let macOSPath = contentsPath.appendingPathComponent("MacOS", isDirectory: true)

        do {
            try FileManager.default.createDirectory(at: resourcesPath, withIntermediateDirectories: true)
            try FileManager.default.createDirectory(at: macOSPath, withIntermediateDirectories: true)
        } catch {
            logger.error("Failed to create bundle directories: \(error.localizedDescription)")
            return
        }

        // Copy icns into Resources
        let destIcon = resourcesPath.appendingPathComponent("AppIcon.icns")
        try? FileManager.default.removeItem(at: destIcon)
        do {
            try FileManager.default.copyItem(at: icnsURL, to: destIcon)
        } catch {
            logger.error("Failed to copy icon: \(error.localizedDescription)")
            return
        }

        // Write Info.plist
        let plist = """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
          "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0">
        <dict>
            <key>CFBundleName</key>
            <string>Scan my Permissions</string>
            <key>CFBundleDisplayName</key>
            <string>Scan my Permissions</string>
            <key>CFBundleIdentifier</key>
            <string>\(AppConstants.bundleIdentifier)</string>
            <key>CFBundleVersion</key>
            <string>1</string>
            <key>CFBundleShortVersionString</key>
            <string>0.1.0</string>
            <key>CFBundlePackageType</key>
            <string>APPL</string>
            <key>CFBundleIconFile</key>
            <string>AppIcon</string>
            <key>LSMinimumSystemVersion</key>
            <string>14.0</string>
        </dict>
        </plist>
        """
        let plistURL = contentsPath.appendingPathComponent("Info.plist")
        do {
            try plist.write(to: plistURL, atomically: true, encoding: .utf8)
        } catch {
            logger.error("Failed to write Info.plist: \(error.localizedDescription)")
        }

        // Symlink the running executable into MacOS/
        let execDest = macOSPath.appendingPathComponent("Scan my Permissions")
        try? FileManager.default.removeItem(at: execDest)
        if let execPath = Bundle.main.executablePath {
            do {
                try FileManager.default.createSymbolicLink(atPath: execDest.path, withDestinationPath: execPath)
            } catch {
                logger.error("Failed to create executable symlink: \(error.localizedDescription)")
            }
        }

        // Register the wrapper bundle with Launch Services so Stage Manager picks up the icon
        LSRegisterURL(bundlePath as CFURL, true)
    }

    /// Creates a shield-style app icon and sets it as the application's dock tile icon.
    /// Also generates an .icns and registers a wrapper bundle for Stage Manager support.
    static func setAppIcon() {
        let image = renderIcon(size: 512)

        NSApp.applicationIconImage = image
        NSApp.dockTile.contentView = NSImageView(image: image)
        NSApp.dockTile.display()

        // Generate .icns and register wrapper bundle for Stage Manager
        if let icnsURL = generateICNS() {
            registerAppBundle(icnsURL: icnsURL)
        }
    }
}
