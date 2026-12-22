import Core
import SwiftUI

extension DiskCategory {
    var title: LocalizedStringResource {
        switch self {
        case .apps: .categoryApps
        case .caches: .categoryCaches
        case .docker: .categoryDocker
        case .node: .categoryNode
        case .ide: .categoryIde
        case .models: .categoryModels
        case .agents: .categoryAgents
        case .xcode: .categoryXcode
        case .other: .categoryOther
        }
    }

    var color: Color {
        switch self {
        case .apps: .catApps
        case .caches: .catCaches
        case .docker: .catDocker
        case .node: .catNode
        case .ide: .catIDE
        case .models: .catModels
        case .agents: .catAgents
        case .xcode: .catXcode
        case .other: .catOther
        }
    }
}
