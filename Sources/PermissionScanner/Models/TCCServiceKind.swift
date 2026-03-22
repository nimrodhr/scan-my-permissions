import SwiftUI

/// Maps TCC service identifier strings to human-friendly metadata.
enum TCCServiceKind: String, CaseIterable, Identifiable, Hashable {
    // Critical (weight 10)
    case fullDiskAccess      = "kTCCServiceSystemPolicyAllFiles"
    case screenCapture       = "kTCCServiceScreenCapture"

    // High (weight 8)
    case accessibility       = "kTCCServiceAccessibility"
    case inputMonitoring     = "kTCCServiceListenEvent"
    case postEvent           = "kTCCServicePostEvent"

    // High (weight 6)
    case camera              = "kTCCServiceCamera"
    case microphone          = "kTCCServiceMicrophone"

    // Medium (weight 4)
    case automation          = "kTCCServiceAppleEvents"
    case sysAdminFiles       = "kTCCServiceSystemPolicySysAdminFiles"
    case localNetwork        = "kTCCServiceLocalNetwork"

    // Low (weight 2)
    case contacts            = "kTCCServiceAddressBook"
    case contactsFull        = "kTCCServiceContactsFull"
    case contactsLimited     = "kTCCServiceContactsLimited"
    case calendar            = "kTCCServiceCalendar"
    case reminders           = "kTCCServiceReminders"
    case photos              = "kTCCServicePhotos"
    case photosAdd           = "kTCCServicePhotosAdd"
    case mediaLibrary        = "kTCCServiceMediaLibrary"
    case bluetooth           = "kTCCServiceBluetoothAlways"
    case speechRecognition   = "kTCCServiceSpeechRecognition"
    case developerTool       = "kTCCServiceDeveloperTool"
    case focusStatus         = "kTCCServiceFocusStatus"
    case location            = "kTCCServiceLocation"

    var id: String { rawValue }

    // MARK: - Display

    var displayName: String {
        switch self {
        case .fullDiskAccess:    return "Full Disk Access"
        case .screenCapture:     return "Screen Recording"
        case .accessibility:     return "Accessibility"
        case .inputMonitoring:   return "Input Monitoring"
        case .postEvent:         return "Post Events (Input)"
        case .camera:            return "Camera"
        case .microphone:        return "Microphone"
        case .automation:        return "Automation"
        case .sysAdminFiles:     return "Admin Files"
        case .localNetwork:      return "Local Network"
        case .contacts:          return "Contacts"
        case .contactsFull:      return "Contacts (Full)"
        case .contactsLimited:   return "Contacts (Limited)"
        case .calendar:          return "Calendar"
        case .reminders:         return "Reminders"
        case .photos:            return "Photos"
        case .photosAdd:         return "Photos (Add Only)"
        case .mediaLibrary:      return "Media Library"
        case .bluetooth:         return "Bluetooth"
        case .speechRecognition: return "Speech Recognition"
        case .developerTool:     return "Developer Tools"
        case .focusStatus:       return "Focus Status"
        case .location:          return "Location"
        }
    }

    var systemImage: String {
        switch self {
        case .fullDiskAccess:    return "internaldrive"
        case .screenCapture:     return "rectangle.dashed.badge.record"
        case .accessibility:     return "accessibility"
        case .inputMonitoring:   return "keyboard"
        case .postEvent:         return "cursorarrow.click"
        case .camera:            return "camera"
        case .microphone:        return "mic"
        case .automation:        return "gearshape.2"
        case .sysAdminFiles:     return "doc.badge.gearshape"
        case .localNetwork:      return "network"
        case .contacts:          return "person.crop.rectangle"
        case .contactsFull:      return "person.crop.rectangle.fill"
        case .contactsLimited:   return "person.crop.rectangle"
        case .calendar:          return "calendar"
        case .reminders:         return "checklist"
        case .photos:            return "photo"
        case .photosAdd:         return "photo.badge.plus"
        case .mediaLibrary:      return "music.note.list"
        case .bluetooth:         return "wave.3.right"
        case .speechRecognition: return "waveform"
        case .developerTool:     return "hammer"
        case .focusStatus:       return "moon"
        case .location:          return "location"
        }
    }

    /// Risk weight: higher = more sensitive. Used by RiskScoringEngine.
    var riskWeight: Int {
        switch self {
        case .fullDiskAccess, .screenCapture:
            return 10
        case .accessibility, .inputMonitoring, .postEvent:
            return 8
        case .camera, .microphone:
            return 6
        case .automation, .sysAdminFiles, .localNetwork:
            return 4
        case .contacts, .contactsFull, .contactsLimited,
             .calendar, .reminders, .photos, .photosAdd,
             .mediaLibrary, .bluetooth, .speechRecognition,
             .developerTool, .focusStatus, .location:
            return 2
        }
    }

    /// The criticality tier label for display grouping.
    var criticalityLabel: String {
        switch riskWeight {
        case 10:   return "Critical"
        case 8:    return "High"
        case 6:    return "High"
        case 4:    return "Medium"
        default:   return "Low"
        }
    }

    /// System Settings deep-link section identifier, if known.
    var settingsSection: String? {
        switch self {
        case .camera:          return "Privacy_Camera"
        case .microphone:      return "Privacy_Microphone"
        case .screenCapture:   return "Privacy_ScreenCapture"
        case .fullDiskAccess:  return "Privacy_AllFiles"
        case .accessibility:   return "Privacy_Accessibility"
        case .inputMonitoring: return "Privacy_ListenEvent"
        case .automation:      return "Privacy_Automation"
        case .photos:          return "Privacy_Photos"
        case .calendar:        return "Privacy_Calendars"
        case .contacts, .contactsFull, .contactsLimited:
            return "Privacy_Contacts"
        case .reminders:       return "Privacy_Reminders"
        case .bluetooth:       return "Privacy_Bluetooth"
        case .localNetwork:    return "Privacy_LocalNetwork"
        case .location:        return "Privacy_LocationServices"
        default:               return nil
        }
    }

    /// A short recommendation about this permission for security-conscious users.
    var recommendation: String {
        switch self {
        case .fullDiskAccess:
            return "Only grant to apps you fully trust. This gives complete access to all files on your Mac, including sensitive data."
        case .screenCapture:
            return "Only allow for apps that genuinely need to record or share your screen (e.g. video conferencing, screen recorders)."
        case .accessibility:
            return "Powerful permission that lets apps control your Mac. Only grant to well-known productivity or assistive tools."
        case .inputMonitoring:
            return "Allows an app to monitor all keyboard and mouse input. Only grant to input-related utilities you trust."
        case .postEvent:
            return "Lets an app simulate keyboard and mouse events. Typically needed by automation tools and remote-desktop apps."
        case .camera:
            return "Review regularly. Revoke for apps that don't need live video access for their core functionality."
        case .microphone:
            return "Review regularly. Revoke for apps that don't require audio recording for their primary purpose."
        case .automation:
            return "Allows an app to control other apps via AppleScript/Apple Events. Grant only when specifically needed."
        case .sysAdminFiles:
            return "Grants access to system administration files. Should only be allowed for system management tools."
        case .localNetwork:
            return "Allows discovery of devices on your local network. Common for media apps and smart home tools."
        case .contacts, .contactsFull, .contactsLimited:
            return "Grants access to your address book. Only allow for apps that need contacts for their core feature."
        case .calendar:
            return "Allows reading and writing calendar events. Grant only to scheduling and productivity apps."
        case .reminders:
            return "Allows access to your reminders. Grant only to task management or productivity apps."
        case .photos, .photosAdd:
            return "Grants access to your photo library. Review if the app truly needs to browse or add photos."
        case .mediaLibrary:
            return "Allows access to Apple Music and your media library. Typical for music players and DJ apps."
        case .bluetooth:
            return "Allows the app to use Bluetooth. Common for fitness trackers, audio devices, and IoT apps."
        case .speechRecognition:
            return "Allows on-device speech recognition. Grant only to apps with voice input features."
        case .developerTool:
            return "Allows running software that doesn't meet system security policies. Only needed for development."
        case .focusStatus:
            return "Lets the app check your Focus/Do Not Disturb status. Low risk, used by messaging apps."
        case .location:
            return "Allows access to your location. Grant only to apps that need location for core features like maps or weather."
        }
    }

    // MARK: - Init from raw DB string

    /// Returns nil for unknown service strings instead of falling back.
    static func from(_ serviceString: String) -> TCCServiceKind? {
        TCCServiceKind(rawValue: serviceString)
    }
}
