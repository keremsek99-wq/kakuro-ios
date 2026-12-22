import Foundation

/// Credit only the improvement. An attempt never replaces a better result.
struct ServiceResult: Equatable {
    let hints: Int
    let slips: Int
    let previousStars: Int

    var earned: Int { ProgressStore.stars(hints: hints, slips: slips) }
    var added: Int { max(0, earned - previousStars) }
    var canImprove: Bool { max(previousStars, earned) < 3 }

    enum Goal: Int, CaseIterable {
        case served, noHints, clean

        var title: String {
            switch self {
            case .served: return String(localized: "Served")
            case .noHints: return String(localized: "No hints")
            case .clean: return String(localized: "No mistakes")
            }
        }
    }

    func achieved(_ goal: Goal) -> Bool {
        switch goal {
        case .served: return true
        case .noHints: return hints == 0
        case .clean: return slips == 0
        }
    }

    /// The animation should skip unearned stars without skipping the last column.
    func visible(_ goal: Goal, starsShown: Int) -> Bool {
        guard achieved(goal) else { return false }
        return Goal.allCases.prefix(through: goal.rawValue).filter { achieved($0) }.count <= starsShown
    }

    func retryAllowed(mode: GameMode, today: String, orderMissed: Bool) -> Bool {
        switch mode {
        case .level: return canImprove
        case .daily(let day): return day == today && (orderMissed || canImprove)
        }
    }
}
