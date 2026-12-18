import AppKit
import SwiftUI

extension ShapeStyle where Self == Color {
    static var bgSunken: Color { .dynamic(light: 0xEEEEEB, dark: 0x202124) }
    static var textPrimary: Color { .dynamic(light: 0x1E1F22, dark: 0xECECEA) }
    static var textSecondary: Color { .dynamic(light: 0x5A5D63, dark: 0xA5A8AD) }
    static var textTertiary: Color { .dynamic(light: 0x66696F, dark: 0x8E9196) }
    static var safetySafe: Color { .dynamic(light: 0x2F7566, dark: 0x7FC4B3) }
    static var safetySafeFill: Color { .dynamic(light: 0xE2EFEB, dark: 0x1D322D) }
    static var safetyReview: Color { .dynamic(light: 0x86630F, dark: 0xDBB565) }
    static var safetyReviewFill: Color { .dynamic(light: 0xF4ECD6, dark: 0x382D16) }
    static var safetyRisky: Color { .dynamic(light: 0xA94A2C, dark: 0xE69277) }
    static var safetyRiskyFill: Color { .dynamic(light: 0xF6E4DD, dark: 0x3C241C) }
    static var safetyProtected: Color { .dynamic(light: 0x5A6270, dark: 0xAAB1BD) }
    static var safetyProtectedFill: Color { .dynamic(light: 0xE5E7EB, dark: 0x2C3037) }
}

extension Color {
    nonisolated static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(
            nsColor: NSColor(name: nil) { appearance in
                let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
                return NSColor.rgb(isDark ? dark : light)
            }
        )
    }
}

private extension NSColor {
    nonisolated static func rgb(_ value: UInt32) -> NSColor {
        NSColor(
            srgbRed: CGFloat((value >> 16) & 0xFF) / 255,
            green: CGFloat((value >> 8) & 0xFF) / 255,
            blue: CGFloat(value & 0xFF) / 255,
            alpha: 1
        )
    }
}
