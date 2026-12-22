import Core
import Foundation

struct AgentPart: Sendable {
    enum Kind: CaseIterable, Sendable {
        case temporary
        case nested
        case builds
        case versions
        case machines
        case history
        case rest
    }

    let kind: Kind
    let paths: [URL]
}
