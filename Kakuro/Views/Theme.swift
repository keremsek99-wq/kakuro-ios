import SwiftUI
import UIKit

/// Colors and type in one place. Every color has a light and a dark value.
enum Theme {
    private static func dynamic(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }

    /// Screen background.
    static let background = dynamic(0xF4EFE6, 0x12161F)
    /// Cards and white cells.
    static let paper = dynamic(0xFFFDF8, 0x1E2431)
    /// Text and digits.
    static let ink = dynamic(0x1F2A44, 0xEEF0F5)
    static let inkSoft = dynamic(0x6B7388, 0x9AA2B5)
    /// Blocks and clue cells.
    static let block = dynamic(0x1F2A44, 0x0B0E14)
    static let clueText = dynamic(0xF4EFE6, 0xC9CEDA)
    static let gridLine = dynamic(0xC9C2B4, 0x39415A)
    static let accent = dynamic(0xE4572E, 0xFF7A52)
    /// The selected cell.
    static let selected = dynamic(0xFAD9B8, 0x6B3A26)
    /// The runs through the selected cell.
    static let runTint = dynamic(0xF6ECDD, 0x2A3145)
    static let wrong = dynamic(0xC62828, 0xFF6B6B)
    static let hinted = dynamic(0x2E7D6B, 0x6FD3B8)
    static let good = dynamic(0x2E7D6B, 0x6FD3B8)

    static func title(_ size: CGFloat) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }

    static func body(_ size: CGFloat = 16, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: 1)
    }
}

/// The filled button used for the main action on a screen.
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.body(18, weight: .semibold))
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Theme.accent.opacity(configuration.isPressed ? 0.8 : 1),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

/// A quieter button on a paper card.
struct CardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.paper.opacity(configuration.isPressed ? 0.7 : 1),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

func timeText(_ seconds: Int) -> String {
    String(format: "%d:%02d", seconds / 60, seconds % 60)
}
