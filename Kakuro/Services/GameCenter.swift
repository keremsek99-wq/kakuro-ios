import GameKit
import UIKit

/// Game Center sign-in and three leaderboards:
/// - daily_time: today's daily special, lowest time wins, resets every day at 00:00 UTC.
/// - lunches: lunches served on the street, all time.
/// - stars: stars earned across the street, all time.
/// Unacknowledged scores are retried on authentication, foreground or the next solve.
@MainActor
final class GameCenter: NSObject, ObservableObject, GKGameCenterControllerDelegate {
    static let shared = GameCenter()
    nonisolated static let dailyBoard = "com.keremsekerci.kakuro.daily_time"
    nonisolated static let lunchesBoard = "com.keremsekerci.kakuro.lunches"
    nonisolated static let starsBoard = "com.keremsekerci.kakuro.stars"
    /// Each hint adds this many seconds to the daily time.
    nonisolated static let hintPenalty = 30
    private let scores = ScoreSync()

    @Published private(set) var signedIn = false
    private var asked = false
    private weak var progress: ProgressStore?

    nonisolated static func dailyScore(seconds: Int, hints: Int) -> Int {
        max(1, seconds) + max(0, hints) * hintPenalty
    }

    func authenticate() {
        guard !asked, !Ads.screenshotMode, !Ads.runningTests else { return }
        asked = true
        GKLocalPlayer.local.authenticateHandler = { viewController, _ in
            Task { @MainActor in
                if let viewController, let top = Ads.topViewController() {
                    top.present(viewController, animated: true)
                }
                GameCenter.shared.signedIn = GKLocalPlayer.local.isAuthenticated
                if GKLocalPlayer.local.isAuthenticated { GameCenter.shared.submitTotals() }
            }
        }
    }

    func attach(_ progress: ProgressStore) {
        self.progress = progress
        submitTotals()
    }

    func submitTotals() {
        flush()
    }

    func submitDaily(day: String, seconds: Int, hints: Int) {
        flush(daily: (day, GameCenter.dailyScore(seconds: seconds, hints: hints)))
    }

    private func flush(daily: (day: String, score: Int)? = nil) {
        guard !Ads.screenshotMode, !Ads.runningTests else { return }
        let player = GKLocalPlayer.local
        guard player.isAuthenticated, !player.gamePlayerID.isEmpty else { return }
        var totals: [String: Int] = [:]
        if let progress {
            totals[Self.lunchesBoard] = max(0, progress.state.level - 1)
            totals[Self.starsBoard] = progress.totalStars
        }
        let jobs = scores.begin(playerID: player.gamePlayerID, today: PackStore.dayString(),
                                totals: totals, daily: daily)
        for job in jobs {
            GKLeaderboard.submitScore(job.value, context: 0, player: player,
                                      leaderboardIDs: [job.board]) { [weak self] error in
                let succeeded = error == nil
                Task { @MainActor in
                    guard let self else { return }
                    let improved = self.scores.complete(job, succeeded: succeeded)
                    if improved, GKLocalPlayer.local.gamePlayerID == job.playerID {
                        self.submitTotals()
                    }
                }
            }
        }
    }

    func showLeaderboards() {
        present(GKGameCenterViewController(state: .leaderboards))
    }

    func showDailyBoard() {
        present(GKGameCenterViewController(leaderboardID: GameCenter.dailyBoard, playerScope: .global, timeScope: .today))
    }

    private func present(_ controller: GKGameCenterViewController) {
        if !GKLocalPlayer.local.isAuthenticated { authenticate() }
        guard let top = Ads.topViewController() else { return }
        controller.gameCenterDelegate = self
        top.present(controller, animated: true)
    }

    nonisolated func gameCenterViewControllerDidFinish(_ gameCenterViewController: GKGameCenterViewController) {
        Task { @MainActor in gameCenterViewController.dismiss(animated: true) }
    }
}

/// GameKit callbacks can arrive after another solve, a player switch, or midnight.
/// Keep just the best target for each board and acknowledge the exact value sent.
@MainActor
final class ScoreSync {
    struct Submission: Equatable {
        let playerID: String
        let board: String
        let value: Int
        let day: String?
    }

    private struct Record: Codable, Equatable {
        var day = ""
        var acknowledged: [String: Int] = [:]
        var pending: [String: Int] = [:]
    }

    private let defaults: UserDefaults
    private var inFlight: [Submission] = []

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    // The old gcSentTotals key mixed accounts and recorded unconfirmed writes.
    private func key(_ playerID: String) -> String { "gameCenter.v2.\(playerID)" }

    private func load(_ playerID: String) -> Record {
        guard let data = defaults.data(forKey: key(playerID)),
              let record = try? JSONDecoder().decode(Record.self, from: data) else { return Record() }
        return record
    }

    private func save(_ record: Record, for playerID: String) {
        if let data = try? JSONEncoder().encode(record) {
            defaults.set(data, forKey: key(playerID))
        }
    }

    func begin(playerID: String, today: String, totals: [String: Int],
               daily: (day: String, score: Int)? = nil) -> [Submission] {
        let dailyID = GameCenter.dailyBoard
        let old = load(playerID)
        var record = old
        if record.day != today {
            record.day = today
            record.acknowledged[dailyID] = nil
            record.pending[dailyID] = nil
        }
        for (board, value) in totals where board != dailyID && value > 0 {
            if value > (record.acknowledged[board] ?? 0) && value > (record.pending[board] ?? 0) {
                record.pending[board] = value
            }
        }
        if let daily, daily.day == today, daily.score > 0,
           daily.score < (record.acknowledged[dailyID] ?? Int.max),
           daily.score < (record.pending[dailyID] ?? Int.max) {
            record.pending[dailyID] = daily.score
        }
        if record != old { save(record, for: playerID) }

        var jobs: [Submission] = []
        for (board, value) in record.pending {
            let day = board == dailyID ? today : nil
            if inFlight.contains(where: { $0.playerID == playerID && $0.board == board && $0.day == day }) {
                continue
            }
            jobs.append(Submission(playerID: playerID, board: board, value: value, day: day))
        }
        inFlight.append(contentsOf: jobs)
        return jobs
    }

    /// Only flush immediately if a better score arrived while waiting. A failed
    /// unchanged value stays on disk for the next external retry, avoiding a loop.
    @discardableResult
    func complete(_ job: Submission, succeeded: Bool) -> Bool {
        guard let index = inFlight.firstIndex(of: job) else { return false }
        inFlight.remove(at: index)
        var record = load(job.playerID)
        guard job.day == nil || job.day == record.day,
              let target = record.pending[job.board] else { return false }
        if succeeded {
            record.acknowledged[job.board] = job.value
            if target == job.value { record.pending[job.board] = nil }
            save(record, for: job.playerID)
        }
        return target != job.value
    }
}
