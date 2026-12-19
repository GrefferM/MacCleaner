import Core
import SwiftUI

extension Safety {
    var title: LocalizedStringResource {
        switch self {
        case .safe: .safetySafe
        case .review: .safetyReview
        case .risky: .safetyRisky
        case .protected: .safetyProtected
        }
    }

    var symbol: String {
        switch self {
        case .safe: "checkmark.circle"
        case .review: "eye"
        case .risky: "exclamationmark.triangle"
        case .protected: "lock"
        }
    }

    var tint: Color {
        switch self {
        case .safe: .safetySafe
        case .review: .safetyReview
        case .risky: .safetyRisky
        case .protected: .safetyProtected
        }
    }

    var fill: Color {
        switch self {
        case .safe: .safetySafeFill
        case .review: .safetyReviewFill
        case .risky: .safetyRiskyFill
        case .protected: .safetyProtectedFill
        }
    }
}
