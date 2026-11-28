import SwiftUI
import UIKit

/// Design tokens: warm off-white + sage, restrained amber for overdue. Light and dark.
enum Theme {
    static let background = Color(light: 0xF7F5F0, dark: 0x0E100F)
    static let card = Color(light: 0xFFFFFF, dark: 0x1A1D1B)
    static let sage = Color(light: 0x7E9A76, dark: 0x9DB894)
    static let sageDeep = Color(light: 0x3F5B44, dark: 0x6F8F68)
    static let sageWash = Color(light: 0xE5EBE0, dark: 0x1F2720)
    static let amber = Color(light: 0xA8722C, dark: 0xD9A35A)
    static let amberWash = Color(light: 0xF6ECDD, dark: 0x2A2219)
    /// AlarmKit encodes the tint, so it must be a plain (non-dynamic) color.
    static let alarmTint = Color(red: 0.31, green: 0.45, blue: 0.33)

    enum Space {
        static let xs: CGFloat = 4, s: CGFloat = 8, m: CGFloat = 12, l: CGFloat = 16, xl: CGFloat = 24, page: CGFloat = 20
    }
    enum Radius {
        static let card: CGFloat = 20, tile: CGFloat = 12, row: CGFloat = 16
    }
    static let spring = Animation.spring(response: 0.38, dampingFraction: 0.86)
}

extension Color {
    init(light: UInt32, dark: UInt32) {
        self = Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

/// White card with a whisper of shadow (shadow only in light mode).
struct CardBackground: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    var radius: CGFloat = Theme.Radius.card

    func body(content: Content) -> some View {
        content
            .background(Theme.card, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .shadow(color: .black.opacity(scheme == .dark ? 0 : 0.045), radius: 10, y: 3)
    }
}

extension View {
    func card(radius: CGFloat = Theme.Radius.card) -> some View { modifier(CardBackground(radius: radius)) }
}
