import Foundation

enum Staleness {
    static let months = 3

    static func since(_ now: Date) -> Date {
        Calendar.current.date(byAdding: .month, value: -months, to: now) ?? now
    }
}
