import SwiftUI

@main
struct KakuroApp: App {
    @StateObject private var progress = KakuroApp.makeProgress()
    @StateObject private var store = Store.shared
    @Environment(\.scenePhase) private var scenePhase

    init() {
        Analytics.start()
        ReviewPrompt().recordLaunch()
    }

    var body: some Scene {
        WindowGroup {
            HomeView(initialMode: KakuroApp.debugMode())
                .environmentObject(progress)
                .environmentObject(store)
                .preferredColorScheme(.light)
                .onAppear {
                    store.attach(progress)
                    GameCenter.shared.attach(progress)
                    Sounds.enabled = progress.state.sound
                    GameCenter.shared.authenticate()
                }
                .onChange(of: scenePhase) { _, phase in
                    // A launch that asked before the app was active retries once it is.
                    if phase == .active {
                        GameCenter.shared.submitTotals()
                        Track.visit()
                        Ads.shared.prepareIfNeeded()
                        progress.refreshReminders()
                    }
                }
        }
    }

    /// Debug launch arguments for CI screenshots:
    ///   -seedState empty|sample   a fresh player, or one some way into the game
    ///   -screen home|level|daily|solved|hints|noads|howto
    ///   -level N
    private static func makeProgress() -> ProgressStore {
        #if DEBUG
        if let seed = UserDefaults.standard.string(forKey: "seedState") {
            // A throwaway suite, so a seeded run never touches real progress.
            let name = "ci-seed"
            UserDefaults.standard.removePersistentDomain(forName: name)
            let store = ProgressStore(defaults: UserDefaults(suiteName: name) ?? .standard)
            if seed == "sample" { store.seedSample() }
            return store
        }
        #endif
        return ProgressStore()
    }

    private static func debugMode() -> DebugScreen? {
        #if DEBUG
        let defaults = UserDefaults.standard
        guard let screen = defaults.string(forKey: "screen") else { return nil }
        let level = defaults.integer(forKey: "level")
        return DebugScreen(name: screen, level: level > 0 ? level : nil)
        #else
        return nil
        #endif
    }
}

/// A screen to open straight away, for CI screenshots.
struct DebugScreen: Equatable {
    let name: String
    let level: Int?
}
