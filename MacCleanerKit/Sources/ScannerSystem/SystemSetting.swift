import Core
import Foundation

enum SystemSetting: CaseIterable {
    case siri
    case intelligence
    case spotlight
    case analytics
    case mediaAnalysis
    case suggestions
    case updates

    var id: String {
        switch self {
        case .siri: "siri"
        case .intelligence: "intelligence"
        case .spotlight: "spotlight"
        case .analytics: "analytics"
        case .mediaAnalysis: "media-analysis"
        case .suggestions: "suggestions"
        case .updates: "updates"
        }
    }

    func owns(_ process: String) -> Bool {
        let name = process.lowercased()

        switch self {
        case .siri: return name.contains("siri") || name.hasPrefix("assistant")
        case .intelligence:
            return name.contains("intelligence") || name.contains("generative") || name.hasPrefix("imageplayground")
        case .spotlight: return name.hasPrefix("mds") || name.hasPrefix("mdworker") || name.contains("spotlight")
        case .analytics: return name.contains("analytics") || name.hasPrefix("diagnostic")
        case .mediaAnalysis: return name.hasSuffix("analysisd")
        case .suggestions:
            return (name.hasPrefix("biome") && !name.hasPrefix("biometric")) || name.hasPrefix("suggest")
                || name.hasPrefix("knowledge")
        case .updates: return name.hasPrefix("softwareupdate")
        }
    }

    var title: LocalizedStringResource {
        switch self {
        case .siri: .systemSiriTitle
        case .intelligence: .systemIntelligenceTitle
        case .spotlight: .systemSpotlightTitle
        case .analytics: .systemAnalyticsTitle
        case .mediaAnalysis: .systemMediaTitle
        case .suggestions: .systemSuggestionsTitle
        case .updates: .systemUpdatesTitle
        }
    }

    var summary: LocalizedStringResource {
        switch self {
        case .siri: .systemSiriSummary
        case .intelligence: .systemIntelligenceSummary
        case .spotlight: .systemSpotlightSummary
        case .analytics: .systemAnalyticsSummary
        case .mediaAnalysis: .systemMediaSummary
        case .suggestions: .systemSuggestionsSummary
        case .updates: .systemUpdatesSummary
        }
    }
}
