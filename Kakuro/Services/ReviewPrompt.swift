import Foundation

/// Decides when to ask for an App Store rating: after a solved puzzle, never on launch,
/// and with nothing offered in return. iOS has the last word on whether the sheet appears.
@MainActor
struct ReviewPrompt {
    nonisolated static let minSolved = 4
    nonisolated static let minAge: TimeInterval = 24 * 60 * 60

    private static let firstLaunchKey = "review.firstLaunch"
    private static let versionKey = "review.promptedVersion"
    private static let countKey = "review.review_prompt_shown"

    private let defaults: UserDefaults
    private let version: String

    init(defaults: UserDefaults = .standard,
         version: String = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "") {
        self.defaults = defaults
        self.version = version
    }

    /// Local count, because analytics is off unless an app id is configured.
    var shownCount: Int { defaults.integer(forKey: Self.countKey) }

    /// Installs from before this feature start counting at their first launch with it.
    func recordLaunch(now: Date = Date()) {
        guard defaults.object(forKey: Self.firstLaunchKey) == nil else { return }
        defaults.set(now, forKey: Self.firstLaunchKey)
    }

    func isDue(solved: Int, now: Date = Date()) -> Bool {
        guard solved >= Self.minSolved,
              defaults.string(forKey: Self.versionKey) != version,
              let first = defaults.object(forKey: Self.firstLaunchKey) as? Date else { return false }
        return now.timeIntervalSince(first) >= Self.minAge
    }

    func markShown() {
        defaults.set(version, forKey: Self.versionKey)
        defaults.set(shownCount + 1, forKey: Self.countKey)
        Track.reviewPromptShown()
    }
}
