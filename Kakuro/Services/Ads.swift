import SwiftUI
import UIKit
import AppTrackingTransparency
@preconcurrency import GoogleMobileAds
import UserMessagingPlatform

/// At most one outstanding request, including any wait after a failed load.
/// A new foreground or shop visit can retry an empty cache without looping on no-fill.
struct RewardedLoad {
    private(set) var inFlight = false
    private var retryAt = Date.distantPast
    private var backoff: TimeInterval = 2

    mutating func begin(now: Date = Date()) -> TimeInterval? {
        guard !inFlight else { return nil }
        inFlight = true
        return max(0, min(30, retryAt.timeIntervalSince(now)))
    }

    mutating func end(success: Bool, now: Date = Date()) {
        inFlight = false
        retryAt = success ? .distantPast : now.addingTimeInterval(backoff)
        backoff = success ? 2 : min(30, backoff * 2)
    }
}

/// Google AdMob: consent first (UMP, shown where the law asks for it), then the
/// iOS tracking prompt, then the SDK. The prompt is requested on first launch,
/// once the app is active, and the SDK does not start until that decision is in.
/// Allow uses personalized ads. Don't Allow uses non-personalized ads only.
/// Rewarded ads for extra hints; interstitials after a solved puzzle, before the
/// next one opens (rules in `AdPolicy`).
/// This is the only file that imports the Google SDKs.
@MainActor
final class Ads: NSObject, ObservableObject, FullScreenContentDelegate {
    static let shared = Ads()

    /// How a rewarded ad ended. `unavailable`: nothing loaded (offline, no fill, expired).
    enum RewardedResult: String {
        case earned, closed, unavailable
    }

    @Published private(set) var rewardedReady = false
    @Published private var rewardedLoad = RewardedLoad()
    @Published private var presentingReward = false
    var rewardedBusy: Bool { preparing || rewardedLoad.inFlight || presentingReward }
    @Published private(set) var privacyOptionsRequired = false

    /// Set by the game screen; an interstitial never shows anywhere else.
    var gameOnScreen = false

    private var rewarded: RewardedAd?
    private var interstitial: InterstitialAd?
    private var rewardedLoadedAt = Date.distantPast
    private var interstitialLoadedAt = Date.distantPast
    private var interstitialWanted = false
    private var started = false
    @Published private var preparing = false
    private var loadingInterstitial = false
    /// True once this launch has a tracking decision (Allow, Don't Allow, or restricted).
    /// Stays false when the prompt could not be shown, so the next foreground retries.
    private var trackingDecided = false
    /// True after a consent-info refresh succeeded this launch. A network failure stays false and retries.
    private var consentUpdated = false
    /// Last full-screen ad (interstitial or rewarded). Counts from launch, so a
    /// session never opens with an interstitial.
    private var lastFullScreenAd = Date()
    /// Solved levels since the last interstitial (this session).
    private var levelsSinceInterstitial = 0
    private var rewardID: UUID?
    private var onRewardedDone: ((RewardedResult) -> Void)?
    private var onInterstitialDone: (() -> Void)?
    private var interstitialLevel = 0

    private override init() {
        super.init()
        // Ads kept in memory while the app slept may have expired.
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification,
                                               object: nil, queue: .main) { _ in
            Task { @MainActor in Ads.shared.refreshIfStale() }
        }
    }

    private var rewardedUnit: String {
        Ads.isTestFlight ? Ads.testRewardedUnit : Ads.infoString("KakuroRewardedUnit")
    }
    private var interstitialUnit: String {
        Ads.isTestFlight ? Ads.testInterstitialUnit : Ads.infoString("KakuroInterstitialUnit")
    }

    /// Google's public demo units. TestFlight testers see these instead of real
    /// ads, so taps during testing never count as invalid traffic on the account.
    static let testRewardedUnit = "ca-app-pub-3940256099942544/1712485313"
    static let testInterstitialUnit = "ca-app-pub-3940256099942544/4411468910"

    /// TestFlight installs carry a sandbox receipt; App Store installs do not.
    static var isTestFlight: Bool {
        Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
    }

    /// Ads are on when ad unit IDs are configured.
    var configured: Bool { !rewardedUnit.isEmpty }

    private static func infoString(_ key: String) -> String {
        (Bundle.main.object(forInfoDictionaryKey: key) as? String ?? "")
            .trimmingCharacters(in: .whitespaces)
    }

    static var screenshotMode: Bool {
        #if DEBUG
        return UserDefaults.standard.string(forKey: "seedState") != nil
        #else
        return false
        #endif
    }

    /// Unit tests launch the app as the test host. The tracking prompt and the ad SDK stay out of that.
    static var runningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    /// Asks for consent (where needed) and tracking once the app is active, then loads ads.
    /// Safe to call again: a prompt that could not be shown is retried, and a started SDK is left alone.
    func prepareIfNeeded() {
        guard configured, !started, !preparing, !Ads.screenshotMode, !Ads.runningTests else { return }
        preparing = true
        Task { await self.prepare() }
    }

    private func prepare() async {
        defer { preparing = false }
        // The system dialog is dropped unless a screen is up and the app is active.
        // A call during launch returns without showing anything.
        guard await waitUntilReadyForPrompt() else { return }
        if !consentUpdated {
            consentUpdated = await updateConsent()
        }
        if !trackingDecided {
            trackingDecided = await requestTrackingIfNeeded()
        }
        // No ad request until the player has answered the tracking prompt.
        guard trackingDecided else { return }
        startIfAllowed()
    }

    /// Active, with a view controller, so a consent form has somewhere to land.
    private func waitUntilReadyForPrompt() async -> Bool {
        for _ in 0..<50 {
            if UIApplication.shared.applicationState == .active, Ads.topViewController() != nil {
                return true
            }
            try? await Task.sleep(nanoseconds: 100_000_000)
        }
        return UIApplication.shared.applicationState == .active
    }

    /// Returns true when Google's consent info was refreshed. The form shows only where it is required.
    private func updateConsent() async -> Bool {
        await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            ConsentInformation.shared.requestConsentInfoUpdate(with: RequestParameters()) { error in
                Task { @MainActor in
                    if error == nil {
                        try? await ConsentForm.loadAndPresentIfRequired(from: Ads.topViewController())
                    }
                    self.privacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
                    continuation.resume(returning: error == nil)
                }
            }
        }
    }

    /// Called whenever a level opens: loads an interstitial only when one can come
    /// soon, and swaps out ads that have sat in memory for too long.
    func levelOpened(_ level: Int, noAds: Bool) {
        interstitialWanted = AdPolicy.preloadsInterstitial(level: level, noAds: noAds)
        if !interstitialWanted { interstitial = nil }
        refreshIfStale()
    }

    /// Shows the system tracking prompt once, after the first screen has settled.
    /// Returns false when the prompt could not be shown, so the caller does not start AdMob.
    private func requestTrackingIfNeeded() async -> Bool {
        if trackingConsent != .notDetermined { return true }
        // One second after the app is active. The same turn as launch does not present the dialog.
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        guard UIApplication.shared.applicationState == .active else { return false }
        guard trackingConsent == .notDetermined else { return true }
        let status = await ATTrackingManager.requestTrackingAuthorization()
        return status != .notDetermined
    }

    private var trackingConsent: AdPolicy.TrackingConsent {
        switch ATTrackingManager.trackingAuthorizationStatus {
        case .authorized: return .authorized
        case .notDetermined: return .notDetermined
        case .denied, .restricted: return .denied
        @unknown default: return .denied
        }
    }

    private func startIfAllowed() {
        guard !started, ConsentInformation.shared.canRequestAds else { return }
        guard AdPolicy.mayStartAds(tracking: trackingConsent) else { return }
        started = true
        // A quiet number puzzle for every age: only G-rated ads.
        MobileAds.shared.requestConfiguration.maxAdContentRating = .general
        applyPersonalization()
        MobileAds.shared.start()
        refreshIfStale()
    }

    /// Personalized ads only after Allow. Otherwise non-personalized requests, and no
    /// publisher first-party id (that id is AdMob's cross-session personalization).
    private func applyPersonalization() {
        let personalized = AdPolicy.allowsPersonalizedAds(tracking: trackingConsent)
        MobileAds.shared.requestConfiguration.setPublisherFirstPartyIDEnabled(personalized)
    }

    private func adRequest() -> Request {
        applyPersonalization()
        let request = Request()
        guard !AdPolicy.allowsPersonalizedAds(tracking: trackingConsent) else { return request }
        let extras = Extras()
        extras.additionalParameters = ["npa": "1"]
        request.register(extras)
        return request
    }

    /// Used by the hint shop, including a retry after an offline launch.
    func prepareRewarded() {
        if started { refreshIfStale() } else { prepareIfNeeded() }
    }

    /// A missing ad needs another request just as much as an expired one.
    func refreshIfStale() {
        guard started else { return }
        if !presentingReward, !AdPolicy.isFresh(loadedAt: rewardedLoadedAt) {
            rewarded = nil
            rewardedReady = false
        }
        if onInterstitialDone == nil, !AdPolicy.isFresh(loadedAt: interstitialLoadedAt) {
            interstitial = nil
        }
        if rewarded == nil, !presentingReward { Task { await loadRewarded() } }
        if interstitialWanted, interstitial == nil { Task { await loadInterstitial() } }
    }

    private func loadRewarded() async {
        guard started, rewarded == nil, !presentingReward, !rewardedUnit.isEmpty,
              let delay = rewardedLoad.begin() else { return }
        defer { rewardedLoad.end(success: rewarded != nil) }
        do {
            if delay > 0 { try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000)) }
            guard UIApplication.shared.applicationState == .active,
                  ConsentInformation.shared.canRequestAds else { return }
            let ad = try await RewardedAd.load(with: rewardedUnit, request: adRequest())
            ad.fullScreenContentDelegate = self
            rewarded = ad
            rewardedLoadedAt = Date()
            rewardedReady = true
        } catch {
            rewardedReady = false
        }
    }

    private func loadInterstitial() async {
        guard started, !loadingInterstitial, interstitialWanted, interstitial == nil,
              !interstitialUnit.isEmpty, ConsentInformation.shared.canRequestAds else { return }
        loadingInterstitial = true
        defer { loadingInterstitial = false }
        do {
            let ad = try await InterstitialAd.load(with: interstitialUnit, request: adRequest())
            guard interstitialWanted else { return }
            ad.fullScreenContentDelegate = self
            interstitial = ad
            interstitialLoadedAt = Date()
        } catch {
            interstitial = nil
        }
    }

    /// Bind the reward callback to this presentation. A stale callback cannot
    /// credit the next video, and each completion is consumed at most once.
    func showRewarded(completion: @escaping (RewardedResult) -> Void) {
        refreshIfStale()
        guard !presentingReward, onInterstitialDone == nil, rewardedReady,
              let ad = rewarded, let top = Ads.topViewController(),
              UIApplication.shared.applicationState == .active,
              ConsentInformation.shared.canRequestAds else {
            completion(.unavailable)
            return
        }
        let id = UUID()
        rewardID = id
        presentingReward = true
        rewardedReady = false
        onRewardedDone = completion
        ad.present(from: top) {
            Task { @MainActor in Ads.shared.resolveReward(id, result: .earned) }
        }
    }

    private func resolveReward(_ id: UUID, result: RewardedResult) {
        guard rewardID == id else { return }
        rewardID = nil
        let done = onRewardedDone
        onRewardedDone = nil
        done?(result)
    }

    /// After a solved puzzle, on the way to the next one: maybe an interstitial, then `next`.
    func interstitialThen(level: Int, noAds: Bool, _ next: @escaping () -> Void) {
        guard onInterstitialDone == nil, !presentingReward else { return }
        levelsSinceInterstitial += 1
        let since = Date().timeIntervalSince(lastFullScreenAd)
        guard AdPolicy.interstitialAllowed(level: level, noAds: noAds, secondsSinceLast: since,
                                           levelsSinceLast: levelsSinceInterstitial),
              gameOnScreen, UIApplication.shared.applicationState == .active else {
            next()
            return
        }
        refreshIfStale()
        guard let ad = interstitial, let top = Ads.topViewController(),
              ConsentInformation.shared.canRequestAds else {
            if configured && started { Track.interstitial(level: level, result: "unavailable") }
            next()
            return
        }
        onInterstitialDone = next
        interstitialLevel = level
        ad.present(from: top)
    }

    /// Re-opens Google's consent form where it applies (EEA, UK, Switzerland).
    /// Elsewhere there is no form; `fallback` then explains the iOS tracking switch.
    func openPrivacyChoices(fallback: @escaping () -> Void) {
        Task {
            if ConsentInformation.shared.privacyOptionsRequirementStatus == .required {
                do {
                    try await ConsentForm.presentPrivacyOptionsForm(from: Ads.topViewController())
                    return
                } catch {}
            }
            fallback()
        }
    }

    // MARK: - FullScreenContentDelegate

    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        finish(ad, failed: false)
    }

    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        finish(ad, failed: true)
    }

    private func finish(_ ad: FullScreenPresentingAd, failed: Bool) {
        if (ad as AnyObject) === rewarded {
            rewarded = nil
            if !failed { lastFullScreenAd = Date() }
            // The reward callback can arrive just after a normal dismissal.
            Task {
                if let id = rewardID {
                    if !failed { try? await Task.sleep(nanoseconds: 300_000_000) }
                    resolveReward(id, result: failed ? .unavailable : .closed)
                }
                presentingReward = false
                await loadRewarded()
            }
        } else if (ad as AnyObject) === interstitial {
            interstitial = nil
            Track.interstitial(level: interstitialLevel, result: failed ? "unavailable" : "shown")
            if !failed {
                NoAdsOffer.countInterstitial()
                lastFullScreenAd = Date()
                levelsSinceInterstitial = 0
            }
            let done = onInterstitialDone
            onInterstitialDone = nil
            done?()
            Task { await loadInterstitial() }
        }
    }

    // MARK: - Presenting

    static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let window = scenes.flatMap(\.windows).first(where: \.isKeyWindow) ?? scenes.first?.windows.first
        var top = window?.rootViewController
        while let presented = top?.presentedViewController { top = presented }
        return top
    }
}
