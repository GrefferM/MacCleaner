import Foundation

enum SettingState {
    case enabled
    case off
    case indexing
    case modelsOnDisk
    case available
    case sending
    case notSending
    case background
    case idle
    case automatic
    case manual
    case unknown

    var title: LocalizedStringResource {
        switch self {
        case .enabled: .systemStateOn
        case .off: .systemStateOff
        case .indexing: .systemStateIndexing
        case .modelsOnDisk: .systemStateModels
        case .available: .systemStateAvailable
        case .sending: .systemStateSending
        case .notSending: .systemStateNotSending
        case .background: .systemStateBackground
        case .idle: .systemStateIdle
        case .automatic: .systemStateAutomatic
        case .manual: .systemStateManual
        case .unknown: .systemStateUnknown
        }
    }
}
