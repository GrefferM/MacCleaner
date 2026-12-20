import Core
import Foundation

enum Screen: Hashable, CaseIterable {
    case overview
    case disk
    case installed
    case leftovers
    case background
    case system
    case report

    static let scanners: [Screen] = [.disk, .installed, .leftovers, .background, .system]

    var title: LocalizedStringResource {
        switch self {
        case .overview: .screenOverviewTitle
        case .disk: .screenDiskTitle
        case .installed: .screenInstalledTitle
        case .leftovers: .screenLeftoversTitle
        case .background: .screenBackgroundTitle
        case .system: .screenSystemTitle
        case .report: .screenReportTitle
        }
    }

    var symbol: String {
        switch self {
        case .overview: "gauge.medium"
        case .disk: "internaldrive"
        case .installed: "shippingbox"
        case .leftovers: "archivebox"
        case .background: "bolt"
        case .system: "slider.horizontal.3"
        case .report: "doc.text"
        }
    }

    var summary: LocalizedStringResource {
        switch self {
        case .overview: .screenOverviewSummary
        case .disk: .screenDiskSummary
        case .installed: .screenInstalledSummary
        case .leftovers: .screenLeftoversSummary
        case .background: .screenBackgroundSummary
        case .system: .screenSystemSummary
        case .report: .screenReportSummary
        }
    }

    var scanTitle: LocalizedStringResource {
        switch self {
        case .overview, .report: .actionScanAll
        case .disk, .installed, .leftovers, .background, .system: .actionScan
        }
    }

    var hasInspector: Bool {
        switch self {
        case .overview, .system: false
        case .disk, .installed, .leftovers, .background, .report: true
        }
    }

    var scannerID: ScannerID? {
        switch self {
        case .overview, .report: nil
        case .disk: .disk
        case .installed: .installed
        case .leftovers: .leftovers
        case .background: .background
        case .system: .system
        }
    }

    var scannerIDs: [ScannerID] {
        scannerID.map { [$0] } ?? ScannerID.allCases
    }

    var needsFullDiskAccess: Bool {
        switch self {
        case .leftovers, .background: true
        case .overview, .disk, .installed, .system, .report: false
        }
    }

    var tileCaption: LocalizedStringResource {
        switch self {
        case .overview, .report: .screenOverviewSummary
        case .disk: .screenDiskCaption
        case .installed: .screenInstalledCaption
        case .leftovers: .screenLeftoversCaption
        case .background: .screenBackgroundCaption
        case .system: .screenSystemCaption
        }
    }

    func result(_ findings: [Finding]) -> (value: String, caption: LocalizedStringResource) {
        if self == .system {
            return (findings.filter { $0.safety != .safe }.count.formatted(), .resultLoads)
        }

        guard self == .disk else { return (findings.leaves.count.formatted(), .resultFound) }

        let unassessed = findings.unassessedBytes

        if findings.reclaimableBytes == 0 && unassessed > 0 {
            return (unassessed.fileSize, .resultUnassessed)
        }

        return (findings.reclaimableBytes.fileSize, .resultReclaimable)
    }

    init(_ id: ScannerID) {
        switch id {
        case .disk: self = .disk
        case .installed: self = .installed
        case .leftovers: self = .leftovers
        case .background: self = .background
        case .system: self = .system
        }
    }
}
