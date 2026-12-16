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

/// Signal names and parameters in one place, so dashboard queries stay stable.
@MainActor
enum Track {
    static func levelStarted(_ level: Int, tier: String) {
        Analytics.signal("Level.started", ["level": "\(level)", "tier": tier])
    }

    static func levelCompleted(_ level: Int, tier: String, seconds: Int, hints: Int) {
        Analytics.signal("Level.completed", ["level": "\(level)", "tier": tier,
                                             "seconds": "\(seconds)", "hints": "\(hints)"])
    }

    static func dailyCompleted(tier: String, seconds: Int, hints: Int, streak: Int) {
        Analytics.signal("Daily.completed", ["tier": tier, "seconds": "\(seconds)",
                                             "hints": "\(hints)", "streak": "\(streak)"])
    }

    static func regularJoined(_ id: Int, served: Int) {
        Analytics.signal("Regular.joined", ["regular": "\(id)", "served": "\(served)"])
    }

    static func hintUsed(kind: String, level: Int) {
        Analytics.signal("Hint.used", ["kind": kind, "level": "\(level)"])
    }

    /// The player wanted a hint and had none left.
    static func hintsEmpty(level: Int) {
        Analytics.signal("Hint.empty", ["level": "\(level)"])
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
