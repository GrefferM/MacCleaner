import Core
import SwiftUI

extension CoverageItem.Status {
    var symbol: String {
        switch self {
        case .done: Safety.safe.symbol
        case .skipped: "pause.circle"
        case .failed: Safety.risky.symbol
        case .todo: "minus"
        }
    }

    var tint: Color {
        switch self {
        case .done: .safetySafe
        case .skipped: .safetyReview
        case .failed: .safetyRisky
        case .todo: .textTertiary
        }
    }
}
