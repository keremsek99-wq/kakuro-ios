import SwiftUI
import UIKit

/// Otto's Counter: warm, chunky, hand-made. One light look; the app does not follow dark mode.
enum Theme {
    private static func hex(_ value: UInt32) -> Color { Color(uiColor: UIColor(hex: value)) }

    static let sand = hex(0xFFE2A8)
    static let cream = hex(0xFFF9EA)
    static let creamEdge = hex(0xD9C9A3)
    static let brown = hex(0x8A5A3C)
    static let brownEdge = hex(0x6E4428)
    static let dark = hex(0x4A2E1B)
    static let soft = hex(0x6B5E46)
    static let coral = hex(0xE4572E)
    static let coralEdge = hex(0xA83A1A)
    static let yellow = hex(0xF7C94B)
    static let yellowEdge = hex(0xC9972A)
    static let teal = hex(0x2E8C7F)
    static let tealEdge = hex(0x1F6B60)
    static let sky = hex(0xBDE7F5)
    static let hillFar = hex(0x9BDDA0)
    static let hillNear = hex(0x79CC86)
    static let roadEdge = hex(0xE9C47E)
    static let dim = hex(0xEADFC4)
    static let dimEdge = hex(0xD2C4A2)
    static let runTint = hex(0xFFE7A3)
    static let wrong = hex(0xC62828)
    static let hinted = hex(0x1F6B60)

    // Roles used across the sheets.
    static let background = sand
    static let paper = cream
    static let ink = dark
    static let inkSoft = soft
    static let accent = coral
    static let good = teal

    /// Guests are told apart by fur colour.
    static let fur: [Color] = [hex(0xF29C8B), hex(0x9AD1E0), hex(0xC9B6F2), hex(0xA8D8A0), hex(0xF7C94B), hex(0xE8B48A)]

    static func title(_ size: CGFloat) -> Font {
        .system(size: size, weight: .heavy, design: .rounded)
    }

    static func body(_ size: CGFloat = 16, weight: Font.Weight = .medium) -> Font {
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

/// A key with a visible bottom edge that sinks when pressed.
struct ChunkyButtonStyle: ButtonStyle {
    var fill: Color = Theme.cream
    var edge: Color = Theme.creamEdge
    var text: Color = Theme.dark
    var radius: CGFloat = 16
    var depth: CGFloat = 5

    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed
        configuration.label
            .foregroundStyle(text)
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(fill))
            .offset(y: down ? depth : 0)
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(edge).offset(y: depth))
            .padding(.bottom, depth)
    }
}

/// The main action on a screen.
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed
        configuration.label
            .font(Theme.title(21))
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.coral))
            .offset(y: down ? 6 : 0)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.coralEdge).offset(y: 6))
            .padding(.bottom, 6)
    }
}

/// A quieter button on a cream card.
struct CardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed
        configuration.label
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white))
            .offset(y: down ? 4 : 0)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.creamEdge).offset(y: 4))
            .padding(.bottom, 4)
    }
}

/// The striped awning along the top of a screen.
struct Awning: View {
    var stripes = 10

    var body: some View {
        VStack(spacing: 0) {
            Theme.coral
                .frame(height: 6)
                .background(Theme.coral.ignoresSafeArea(edges: .top))
            HStack(spacing: 0) {
                ForEach(0..<stripes, id: \.self) { index in
                    UnevenRoundedRectangle(bottomLeadingRadius: 18, bottomTrailingRadius: 18)
                        .fill(index % 2 == 0 ? Theme.coral : Theme.cream)
                        .frame(height: 22)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

/// A small white capsule for a number with an icon: hints, streak, time.
struct Pill<Icon: View>: View {
    let text: String
    @ViewBuilder var icon: Icon

    var body: some View {
        HStack(spacing: 5) {
            icon
            Text(text)
                .font(Theme.body(17, weight: .bold).monospacedDigit())
                .foregroundStyle(Theme.dark)
        }
        .padding(.horizontal, 12)
        .frame(height: 38)
        .background(Capsule().fill(Color.white))
        .background(Capsule().fill(Theme.creamEdge).offset(y: 4))
        .padding(.bottom, 4)
    }
}

func timeText(_ seconds: Int) -> String {
    String(format: "%d:%02d", seconds / 60, seconds % 60)
}
