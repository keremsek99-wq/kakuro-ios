import Foundation

/// A persistent cosmetic choice. Changing the awning never consumes stars.
/// Only the automatic style follows the district when the street changes.
enum CounterStyle: String, CaseIterable {
    case district, mint, blueberry, cherry, lavender, honey

    var requiredStars: Int {
        switch self {
        case .district: return 0
        case .mint: return Restaurant.milestones[0]
        case .blueberry: return Restaurant.milestones[1]
        case .cherry: return Restaurant.milestones[2]
        case .lavender: return Restaurant.milestones[3]
        case .honey: return Restaurant.milestones[4]
        }
    }

    var title: String {
        switch self {
        case .district: return String(localized: "Match the street")
        case .mint: return String(localized: "Mint")
        case .blueberry: return String(localized: "Blueberry")
        case .cherry: return String(localized: "Cherry")
        case .lavender: return String(localized: "Lavender")
        case .honey: return String(localized: "Honey")
        }
    }

    static func resolved(raw: String, stars: Int) -> CounterStyle {
        guard let style = CounterStyle(rawValue: raw), stars >= style.requiredStars else { return .district }
        return style
    }

    static func nextGoal(stars: Int) -> Int? {
        Restaurant.milestones.first { $0 > stars }
    }

    /// Artwork for each stage lives in CounterIllustration.
    static func upgrade(at stage: Int) -> String {
        switch stage {
        case 1: return String(localized: "Hanging lanterns")
        case 2: return String(localized: "Potted plants")
        case 3: return String(localized: "Brick chimney")
        case 4: return String(localized: "Golden flowers")
        case 5: return String(localized: "String lights")
        case 6: return String(localized: "Wood panels")
        case 7: return String(localized: "Extra seats")
        case 8: return String(localized: "Otto’s sign")
        case 9: return String(localized: "Marquee lights")
        default: return String(localized: "Street stall")
        }
    }
}
