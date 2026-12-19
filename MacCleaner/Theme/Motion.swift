import SwiftUI

enum Motion {
    static let quick = Animation.easeOut(duration: 0.12)
    static let standard = Animation.easeInOut(duration: 0.2)
    static let slow = Animation.easeInOut(duration: 0.32)
    static let spring = Animation.spring(response: 0.35, dampingFraction: 0.85)
    static let stagger = Duration.milliseconds(40)
    static let staggerOut = Duration.milliseconds(25)

    static func animation(_ animation: Animation, reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : animation
    }
}
