import Foundation

struct CleanupRow: Identifiable {
    enum Status: Hashable {
        case choice(isOn: Bool)
        case refused
        case waiting
        case running
        case done
        case returned
        case failed
    }

    let id: URL
    let title: String
    let path: String
    let tag: LocalizedStringResource?
    let reason: String
    let size: Int64?
    let status: Status
}
