import AppKit
import SwiftUI

extension ShapeStyle where Self == Color {
    static var bgWindow: Color { .dynamic(light: 0xF4F4F2, dark: 0x1B1C1E) }
    static var bgSidebar: Color { .dynamic(light: 0xEBEBE8, dark: 0x222326) }
    static var bgCard: Color { .dynamic(light: 0xFFFFFF, dark: 0x27292C) }
    static var bgSunken: Color { .dynamic(light: 0xEEEEEB, dark: 0x202124) }
    static var separatorLine: Color { .dynamic((0xDCDCD7, 0x36383C), increased: (0x9C9C96, 0x74777C)) }
    static var treeLine: Color { .dynamic((0xC4C4BE, 0x55585D), increased: (0x8E8E87, 0x82858A)) }
    static var cardShadow: Color { .dynamic(light: 0x14161A, dark: 0x000000, lightOpacity: 0.06, darkOpacity: 0) }
    static var textPrimary: Color { .dynamic(light: 0x1E1F22, dark: 0xECECEA) }
    static var textSecondary: Color { .dynamic((0x5A5D63, 0xA5A8AD), increased: (0x3E4146, 0xC6C9CD)) }
    static var textTertiary: Color { .dynamic((0x66696F, 0x8E9196), increased: (0x4A4D52, 0xB3B6BB)) }
    static var safetySafe: Color { .dynamic((0x2F7566, 0x7FC4B3), increased: (0x1D5548, 0xA3DCCD)) }
    static var safetySafeFill: Color { .dynamic(light: 0xE2EFEB, dark: 0x1D322D) }
    static var safetyReview: Color { .dynamic((0x86630F, 0xDBB565), increased: (0x624705, 0xEDCE8C)) }
    static var safetyReviewFill: Color { .dynamic(light: 0xF4ECD6, dark: 0x382D16) }
    static var safetyRisky: Color { .dynamic((0xA94A2C, 0xE69277), increased: (0x86331A, 0xF2B09B)) }
    static var safetyRiskyFill: Color { .dynamic(light: 0xF6E4DD, dark: 0x3C241C) }
    static var safetyProtected: Color { .dynamic((0x5A6270, 0xAAB1BD), increased: (0x3E4552, 0xC8CED8)) }
    static var safetyProtectedFill: Color { .dynamic(light: 0xE5E7EB, dark: 0x2C3037) }
    static var catApps: Color { .dynamic(light: 0x6A7380, dark: 0x6A7380) }
    static var catCaches: Color { .dynamic(light: 0x5F82AD, dark: 0x5F82AD) }
    static var catDocker: Color { .dynamic(light: 0x3F8A95, dark: 0x3F8A95) }
    static var catNode: Color { .dynamic(light: 0x6F8F3F, dark: 0x6F8F3F) }
    static var catIDE: Color { .dynamic(light: 0xA87A3E, dark: 0xA87A3E) }
    static var catModels: Color { .dynamic(light: 0x8A6AA3, dark: 0x8A6AA3) }
    static var catAgents: Color { .dynamic(light: 0x6870B0, dark: 0x6870B0) }
    static var catXcode: Color { .dynamic(light: 0xB0606A, dark: 0xB0606A) }
    static var catOther: Color { .dynamic(light: 0x8C8577, dark: 0x8C8577) }
}

extension Color {
    nonisolated static func dynamic(
        light: UInt32,
        dark: UInt32,
        lightOpacity: CGFloat = 1,
        darkOpacity: CGFloat = 1
    ) -> Color {
        Color(
            nsColor: NSColor(name: nil) { appearance in
                let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua

                return isDark ? NSColor.rgb(dark, alpha: darkOpacity) : NSColor.rgb(light, alpha: lightOpacity)
            }
        )
    }
}

extension Color {
    nonisolated static func dynamic(_ normal: (UInt32, UInt32), increased: (UInt32, UInt32)) -> Color {
        Color(
            nsColor: NSColor(name: nil) { appearance in
                let names: [NSAppearance.Name] = [
                    .aqua, .darkAqua, .accessibilityHighContrastAqua, .accessibilityHighContrastDarkAqua,
                ]

                switch appearance.bestMatch(from: names) {
                case .darkAqua?: return .rgb(normal.1, alpha: 1)
                case .accessibilityHighContrastAqua?: return .rgb(increased.0, alpha: 1)
                case .accessibilityHighContrastDarkAqua?: return .rgb(increased.1, alpha: 1)
                default: return .rgb(normal.0, alpha: 1)
                }
            }
        )
    }
}

private extension NSColor {
    nonisolated static func rgb(_ value: UInt32, alpha: CGFloat) -> NSColor {
        NSColor(
            srgbRed: CGFloat((value >> 16) & 0xFF) / 255,
            green: CGFloat((value >> 8) & 0xFF) / 255,
            blue: CGFloat(value & 0xFF) / 255,
            alpha: alpha
        )
    }
}
