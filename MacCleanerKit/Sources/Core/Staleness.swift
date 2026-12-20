import Foundation

public enum Staleness {
    public static let months = 3

    public static func since(_ now: Date) -> Date {
        Calendar.current.date(byAdding: .month, value: -months, to: now) ?? now
    }
}
