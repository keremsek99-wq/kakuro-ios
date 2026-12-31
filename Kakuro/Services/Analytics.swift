import Foundation
import TelemetryDeck

/// Anonymous gameplay analytics (TelemetryDeck). The only file that imports the SDK.
///
/// Sends game events only: level numbers, times, hint counts. No names, no free text.
/// Off when no app id is configured, in CI screenshot runs and under unit tests.
@MainActor
enum Analytics {
    private(set) static var isOn = false

    static func start() {
        guard !isOn, !Ads.screenshotMode, !Ads.runningTests, let appID else { return }
        TelemetryDeck.initialize(config: TelemetryDeck.Config(appID: appID))
        isOn = true
    }

    static func signal(_ name: String, _ parameters: [String: String] = [:]) {
        guard isOn else { return }
        TelemetryDeck.signal(name, parameters: parameters)
    }

    /// The app id from Info.plist (build setting TELEMETRYDECK_APP_ID); nil when unset.
    nonisolated static var appID: String? {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: "KakuroTelemetryAppID") as? String else { return nil }
        let id = raw.trimmingCharacters(in: .whitespaces)
        return id.isEmpty || id.hasPrefix("$(") ? nil : id
    }
}

/// Local milestones let us verify onboarding in debug builds without sending events.
/// An existing install is measured from its first visit on this version.
struct PlayMilestones: Codable, Equatable {
    var firstDay: String?
    var firstCorrect = false
    var returnedOn = Set<Int>()
    var chapters = Set<Int>()
    var fifthLunch = false

    mutating func visit(day: String) -> Int? {
        if firstDay == nil { firstDay = day }
        let offset = PackStore.ordinal(of: day) - PackStore.ordinal(of: firstDay ?? day)
        guard [0, 1, 7].contains(offset), returnedOn.insert(offset).inserted else { return nil }
        return offset
    }
}

@MainActor
enum Track {
    private static let key = "play.milestones.v1"
    private static var local: PlayMilestones = {
        guard let bytes = UserDefaults.standard.data(forKey: key),
              let stored = try? JSONDecoder().decode(PlayMilestones.self, from: bytes) else { return PlayMilestones() }
        return stored
    }()

    private static func saveMilestones() {
        if let data = try? JSONEncoder().encode(local) { UserDefaults.standard.set(data, forKey: key) }
    }

    static func visit() {
        guard !Ads.screenshotMode, !Ads.runningTests,
              let offset = local.visit(day: PackStore.dayString()) else { return }
        saveMilestones()
        Analytics.signal("Play.day", ["offset": String(offset)])
    }

    static func firstCorrect(seconds: Int) {
        guard !Ads.screenshotMode, !Ads.runningTests, !local.firstCorrect else { return }
        local.firstCorrect = true
        saveMilestones()
        Analytics.signal("Play.firstCorrect", ["seconds": String(seconds)])
    }

    static func opened(_ mode: GameMode, tier: String, resumed: Bool, replay: Bool, progress: ProgressStore) {
        var params = ["tier": tier, "replay": String(replay)]
        let scope: String
        switch mode {
        case .daily: scope = "Daily"
        case .level(let n):
            scope = "Level"
            params["level"] = String(n)
            params["cohort"] = progress.cohort.rawValue
        }
        Analytics.signal(scope + (resumed ? ".resumed" : ".started"), params)
    }

    static func completed(_ mode: GameMode, tier: String, seconds: Int, hints: Int,
                          slips: Int, replay: Bool, progress: ProgressStore) {
        guard !Ads.screenshotMode, !Ads.runningTests else { return }
        var params = ["tier": tier, "seconds": String(seconds), "hints": String(hints),
                      "slips": String(slips), "replay": String(replay)]
        switch mode {
        case .level(let number):
            params["level"] = String(number)
            params["cohort"] = progress.cohort.rawValue
            if !replay && [1, 3, 5, 13, 22, 40].contains(number) {
                local.chapters.insert(number)
                saveMilestones()
            }
            Analytics.signal("Level.completed", params)
        case .daily:
            params["streak"] = String(progress.dailyStreak())
            Analytics.signal("Daily.completed", params)
        }
        if progress.state.solvedCount == 5 && !local.fifthLunch {
            local.fifthLunch = true
            saveMilestones()
            Analytics.signal("Play.fifthLunch")
        }
    }

    static func regularJoined(_ id: Int, served: Int) {
        Analytics.signal("Regular.joined", ["regular": "\(id)", "served": "\(served)"])
    }

    static func hintUsed(kind: String, level: Int, daily: Bool) {
        Analytics.signal("Hint.used", ["kind": kind, "board": daily ? "daily" : "ladder", "level": daily ? "0" : String(level)])
    }

    /// The player wanted a hint and had none left.
    static func hintsEmpty(level: Int, daily: Bool) {
        Analytics.signal("Hint.empty", ["board": daily ? "daily" : "ladder", "level": daily ? "0" : String(level)])
    }

    static func hintShopClosed(replenished: Bool, daily: Bool) {
        Analytics.signal("Hint.emptyShopClosed", ["replenished": String(replenished),
                                                   "board": daily ? "daily" : "ladder"])
    }

    static func reviewPromptShown() {
        Analytics.signal("review_prompt_shown")
    }

    static func rewarded(_ result: String) {
        Analytics.signal("Ad.rewarded", ["result": result])
    }

    static func interstitial(level: Int, result: String) {
        Analytics.signal("Ad.interstitial", ["level": "\(level)", "result": result])
    }

    static func noAds(_ event: String) {
        Analytics.signal("NoAds.\(event)")
    }

    static func hintPack(_ event: String, pack: String) {
        Analytics.signal("HintPack.\(event)", ["pack": pack])
    }
}
