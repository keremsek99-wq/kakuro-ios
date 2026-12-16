import AVFoundation

/// Four short sounds synthesised for this game (no third-party audio), bundled as wav.
/// Plays under the ambient session, so the silent switch and other audio win.
@MainActor
enum Sounds {
    enum Cue: String, CaseIterable {
        case place, full, solved, clash
    }

    static var enabled = true
    private static var players: [Cue: AVAudioPlayer] = [:]
    private static var prepared = false

    static func prepare() {
        guard !prepared else { return }
        prepared = true
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        for cue in Cue.allCases {
            guard let url = Bundle.main.url(forResource: cue.rawValue, withExtension: "wav"),
                  let player = try? AVAudioPlayer(contentsOf: url) else { continue }
            player.prepareToPlay()
            players[cue] = player
        }
    }

    static func play(_ cue: Cue) {
        guard enabled, !Ads.screenshotMode, !Ads.runningTests else { return }
        prepare()
        guard let player = players[cue] else { return }
        player.currentTime = 0
        player.play()
    }
}
