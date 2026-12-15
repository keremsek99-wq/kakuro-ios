import GameKit
import UIKit

/// Game Center sign-in and three leaderboards:
/// - daily_time: today's daily special, lowest time wins, resets every day at 00:00 UTC.
/// - lunches: lunches served on the street, all time.
/// - stars: stars earned across the street, all time.
/// Scores for boards not yet created in App Store Connect fail quietly.
@MainActor
final class GameCenter: NSObject, ObservableObject, GKGameCenterControllerDelegate {
    static let shared = GameCenter()
    nonisolated static let dailyBoard = "com.keremsekerci.kakuro.daily_time"
    nonisolated static let lunchesBoard = "com.keremsekerci.kakuro.lunches"
    nonisolated static let starsBoard = "com.keremsekerci.kakuro.stars"
    /// Each hint adds this many seconds to the daily time.
    nonisolated static let hintPenalty = 30
    private static let sentKey = "gcSentTotals"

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

    /// All-time totals, each sent only when it changed.
    func submitTotals() {
        guard GKLocalPlayer.local.isAuthenticated, let progress else { return }
        let totals = [
            GameCenter.lunchesBoard: max(0, progress.state.level - 1),
            GameCenter.starsBoard: progress.totalStars,
        ]
        var sent = UserDefaults.standard.dictionary(forKey: GameCenter.sentKey) as? [String: Int] ?? [:]
        for (board, value) in totals where value > 0 && sent[board] != value {
            GKLeaderboard.submitScore(value, context: 0, player: GKLocalPlayer.local, leaderboardIDs: [board]) { _ in }
            sent[board] = value
        }
        UserDefaults.standard.set(sent, forKey: GameCenter.sentKey)
    }

    func submitDaily(seconds: Int, hints: Int) {
        guard GKLocalPlayer.local.isAuthenticated else { return }
        GKLeaderboard.submitScore(GameCenter.dailyScore(seconds: seconds, hints: hints), context: 0,
                                  player: GKLocalPlayer.local, leaderboardIDs: [GameCenter.dailyBoard]) { _ in }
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
