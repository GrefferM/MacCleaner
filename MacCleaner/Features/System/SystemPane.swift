import Foundation

enum SystemPane {
    private static let base = "x-apple.systempreferences:"

    static func symbol(for id: String) -> String {
        switch id {
        case "system.siri": "waveform"
        case "system.intelligence": "sparkles"
        case "system.spotlight": "magnifyingglass"
        case "system.analytics": "chart.bar"
        case "system.media-analysis": "photo.on.rectangle"
        case "system.suggestions": "lightbulb"
        case "system.updates": "arrow.down.circle"
        default: "gearshape"
        }
    }

    static func url(for id: String) -> URL? {
        let pane = switch id {
        case "system.siri", "system.intelligence": "com.apple.Siri-Settings.extension"
        case "system.spotlight": "com.apple.Spotlight-Settings.extension"
        case "system.analytics": "com.apple.settings.PrivacySecurity.extension?Privacy_Analytics"
        case "system.media-analysis": "com.apple.settings.PrivacySecurity.extension"
        case "system.suggestions": "com.apple.Siri-Settings.extension"
        case "system.updates": "com.apple.Software-Update-Settings.extension"
        default: ""
        }

        return URL(string: base + pane)
    }
}
