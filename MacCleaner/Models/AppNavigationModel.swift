import Combine

@MainActor
final class AppNavigationModel: ObservableObject {
    @Published var selectedSection: AppSection? = .overview
}

enum AppSection: String, CaseIterable, Hashable, Identifiable {
    case overview
    case smartScan
    case largeFiles
    case downloads
    case duplicates
    case similarPhotos
    case junk
    case aiClutter
    case localModels
    case privacyCleanup
    case spaceLens
    case performance
    case maintenance
    case applications
    case appUpdates
    case appSecurity
    case malwareScan
    case appLeftovers
    case startup
    case deviceBackups
    case xcodeStorage
    case diagnosticReports
    case screenCleaning
    case trash
    case tools
    case permissions
    case activity
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: "Home"
        case .smartScan: "Smart Scan"
        case .largeFiles: "Large & Old Files"
        case .downloads: "Downloads"
        case .duplicates: "Exact Duplicates"
        case .similarPhotos: "Similar Photos"
        case .junk: "System Junk"
        case .aiClutter: "AI Clutter"
        case .localModels: "Local AI Models"
        case .privacyCleanup: "Privacy Cleanup"
        case .spaceLens: "Space Lens"
        case .performance: "Performance"
        case .maintenance: "Mac Health"
        case .applications: "Applications"
        case .appUpdates: "App Updater"
        case .appSecurity: "App Security"
        case .malwareScan: "Malware Scan"
        case .appLeftovers: "App Leftovers"
        case .startup: "Startup & Background"
        case .deviceBackups: "Device Backups"
        case .xcodeStorage: "Xcode Storage"
        case .diagnosticReports: "Diagnostic Reports"
        case .screenCleaning: "Screen Cleaning Mode"
        case .trash: "Trash"
        case .tools: "My Tools"
        case .permissions: "Privacy & Permissions"
        case .activity: "Activity"
        case .settings: "Settings"
        }
    }

    var symbol: String {
        switch self {
        case .overview: "house"
        case .smartScan: "sparkles"
        case .largeFiles: "externaldrive.fill"
        case .downloads: "arrow.down.circle"
        case .duplicates: "doc.on.doc"
        case .similarPhotos: "photo.on.rectangle.angled"
        case .junk: "tray.full"
        case .aiClutter: "cpu"
        case .localModels: "shippingbox"
        case .privacyCleanup: "hand.raised.slash"
        case .spaceLens: "square.grid.3x3.fill"
        case .performance: "gauge.with.dots.needle.67percent"
        case .maintenance: "heart.text.square"
        case .applications: "square.stack.3d.up"
        case .appUpdates: "arrow.down.app"
        case .appSecurity: "checkmark.shield"
        case .malwareScan: "shield.lefthalf.filled"
        case .appLeftovers: "folder.badge.questionmark"
        case .startup: "power"
        case .deviceBackups: "iphone.and.arrow.left.and.arrow.right"
        case .xcodeStorage: "hammer"
        case .diagnosticReports: "doc.text.magnifyingglass"
        case .screenCleaning: "sparkles"
        case .trash: "trash"
        case .tools: "wrench.and.screwdriver"
        case .permissions: "hand.raised"
        case .activity: "clock.arrow.circlepath"
        case .settings: "gearshape"
        }
    }

    var navigationShortcutKey: Character? {
        switch self {
        case .overview: "1"
        case .smartScan: "2"
        case .largeFiles: "3"
        case .duplicates: "4"
        case .similarPhotos: "5"
        case .junk: "6"
        case .tools: "7"
        case .permissions: "8"
        case .activity: "9"
        default: nil
        }
    }

    static var navigationShortcutSections: [AppSection] {
        allCases.filter { $0.navigationShortcutKey != nil }
    }

    init(scanKind: ScanKind) {
        switch scanKind {
        case .smart: self = .smartScan
        case .largeAndOld: self = .largeFiles
        case .duplicates: self = .duplicates
        case .junk: self = .junk
        case .aiClutter: self = .aiClutter
        }
    }

    var scanKind: ScanKind? {
        switch self {
        case .smartScan: .smart
        case .largeFiles: .largeAndOld
        case .duplicates: .duplicates
        case .junk: .junk
        case .aiClutter: .aiClutter
        case .overview, .downloads, .trash, .localModels, .privacyCleanup, .similarPhotos, .spaceLens, .performance, .maintenance, .applications, .appUpdates, .appSecurity, .malwareScan, .appLeftovers, .startup, .deviceBackups, .xcodeStorage, .diagnosticReports, .screenCleaning, .tools, .permissions, .activity, .settings: nil
        }
    }
}
