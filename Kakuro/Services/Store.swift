import Foundation
import StoreKit

/// When interstitials may show. Kept free of the ad SDK so it can be tested.
///
/// An interstitial comes after a solved puzzle, on the way to the next one, from
/// level 6 on and at most once every two and a half minutes. A rewarded ad the
/// player chose to watch restarts that clock.
enum AdPolicy {
    static let firstInterstitialLevel = 6
    static let interstitialGap: TimeInterval = 150
    static let levelsBetweenInterstitials = 1
    /// Google treats a loaded ad as expired after an hour; drop it a little earlier.
    static let adLifetime: TimeInterval = 55 * 60
    /// The solved card offers "Remove ads" once, after this many interstitials.
    static let noAdsOfferAfter = 3

    static func interstitialAllowed(level: Int, noAds: Bool, secondsSinceLast: TimeInterval,
                                    levelsSinceLast: Int) -> Bool {
        !noAds && level >= firstInterstitialLevel && secondsSinceLast >= interstitialGap
            && levelsSinceLast >= levelsBetweenInterstitials
    }

    /// Interstitials load only once the player is a level away from the first one.
    static func preloadsInterstitial(level: Int, noAds: Bool) -> Bool {
        !noAds && level >= firstInterstitialLevel - 1
    }

    static func isFresh(loadedAt: Date, now: Date = Date()) -> Bool {
        now.timeIntervalSince(loadedAt) < adLifetime
    }

    /// The player's App Tracking Transparency choice. Kept free of that framework so tests can cover it.
    enum TrackingConsent: Equatable {
        case notDetermined, denied, authorized
    }

    /// The ad SDK stays off until the system prompt has a decision.
    static func mayStartAds(tracking: TrackingConsent) -> Bool {
        tracking != .notDetermined
    }

    /// Personalized ads only after Allow. A denial stays non-personalized.
    static func allowsPersonalizedAds(tracking: TrackingConsent) -> Bool {
        tracking == .authorized
    }
}

/// The one-time "Remove ads" card on the solved screen, shown after the player's third
/// interstitial (lifetime, on this device).
enum NoAdsOffer {
    private static let seenKey = "interstitialsSeen"
    private static let offeredKey = "noAdsOffered"

    static var interstitialsSeen: Int { UserDefaults.standard.integer(forKey: seenKey) }

    static func countInterstitial() {
        UserDefaults.standard.set(interstitialsSeen + 1, forKey: seenKey)
    }

    static var isDue: Bool {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "noAdsOffer") { return true }
        #endif
        return !UserDefaults.standard.bool(forKey: offeredKey) && interstitialsSeen >= AdPolicy.noAdsOfferAfter
    }

    static func markOffered() {
        UserDefaults.standard.set(true, forKey: offeredKey)
    }
}

/// Hint packs: consumable purchases. Each transaction is delivered once.
enum HintPack: String, CaseIterable, Identifiable {
    case small = "com.keremsekerci.kakuro.hints20"
    case medium = "com.keremsekerci.kakuro.hints60"

    var id: String { rawValue }

    var hints: Int {
        switch self {
        case .small: return 20
        case .medium: return 60
        }
    }

    /// Short name for signals: 20, 60.
    var signal: String { "\(hints)" }
}

/// The one-time "No Ads" purchase (StoreKit 2): no interstitials. Rewarded ads for
/// hints stay, because the player asks for those.
/// Also sells hint packs, which are delivered to the ProgressStore once attached.
@MainActor
final class Store: ObservableObject {
    static let shared = Store()
    nonisolated static let noAdsID = "com.keremsekerci.kakuro.noads"
    private static let ownedKey = "noAdsOwned"

    @Published private(set) var noAds: Bool
    @Published private(set) var product: Product? = nil
    /// Hint pack products by id, once the App Store answers.
    @Published private(set) var hintProducts: [String: Product] = [:]
    /// The pack being bought, for its button's spinner.
    @Published private(set) var buyingPack: HintPack? = nil
    /// Where bought hints go. Until it is attached, hint transactions stay
    /// unfinished, so StoreKit hands them over again later.
    private weak var progress: ProgressStore? = nil
    @Published private(set) var busy = false
    @Published var message: String? = nil

    private var updates: Task<Void, Never>? = nil

    init() {
        noAds = Store.debugOwned || UserDefaults.standard.bool(forKey: Store.ownedKey)
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                await self?.handle(result)
            }
        }
        Task { await refresh() }
    }

    /// Price as the App Store shows it; a fallback while the store is unreachable.
    /// Local storefront price; nil until the App Store answers (no guessed currency).
    var priceText: String? { product?.displayPrice }

    /// "Remove ads · ₺149,99", or just "Remove ads" while the price is unknown.
    var removeAdsTitle: String {
        guard let price = priceText else { return String(localized: "Remove ads") }
        return String(localized: "Remove ads · \(price)")
    }

    /// Connects the hint counter and delivers any hint purchase that wasn't delivered yet.
    func attach(_ progress: ProgressStore) {
        guard self.progress !== progress else { return }
        self.progress = progress
        Task {
            for await result in Transaction.unfinished {
                await handle(result)
            }
        }
    }

    func price(of pack: HintPack) -> String? {
        hintProducts[pack.rawValue]?.displayPrice
    }

    func refresh() async {
        if product == nil || hintProducts.isEmpty {
            let ids = [Store.noAdsID] + HintPack.allCases.map(\.rawValue)
            if let products = try? await Product.products(for: ids) {
                for item in products {
                    if item.id == Store.noAdsID {
                        product = item
                    } else {
                        hintProducts[item.id] = item
                    }
                }
            }
        }
        var owned = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result, transaction.productID == Store.noAdsID,
               transaction.revocationDate == nil {
                owned = true
            }
        }
        // Only clear the saved flag when the store answered, so offline launches keep it.
        if owned || product != nil { setOwned(owned) }
    }

    func buy() async {
        message = nil
        if product == nil { await refresh() }
        guard let product else {
            message = String(localized: "The App Store can't be reached right now. Try again in a moment.")
            return
        }
        busy = true
        defer { busy = false }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                await handle(verification)
            case .userCancelled, .pending:
                break
            @unknown default:
                break
            }
        } catch {
            Track.noAds("failed")
            message = String(localized: "The purchase didn't go through. Nothing was charged.")
        }
    }

    func buy(_ pack: HintPack) async {
        message = nil
        if hintProducts[pack.rawValue] == nil { await refresh() }
        guard let item = hintProducts[pack.rawValue] else {
            message = String(localized: "The App Store can't be reached right now. Try again in a moment.")
            return
        }
        Track.hintPack("tapped", pack: pack.signal)
        buyingPack = pack
        defer { buyingPack = nil }
        do {
            switch try await item.purchase() {
            case .success(let verification):
                await handle(verification)
            case .userCancelled, .pending:
                break
            @unknown default:
                break
            }
        } catch {
            Track.hintPack("failed", pack: pack.signal)
            message = String(localized: "The purchase didn't go through. Nothing was charged.")
        }
    }

    func restore() async {
        message = nil
        busy = true
        defer { busy = false }
        try? await AppStore.sync()
        await refresh()
        Track.noAds(noAds ? "restored" : "notFound")
        message = noAds ? String(localized: "Ads are off on this device.") : String(localized: "No purchase to restore for this Apple ID.")
    }

    private func handle(_ result: VerificationResult<Transaction>) async {
        guard case .verified(let transaction) = result else { return }
        if let pack = HintPack(rawValue: transaction.productID) {
            // Refunded packs are not taken back: the hints may already be used.
            guard transaction.revocationDate == nil else {
                await transaction.finish()
                return
            }
            guard let progress else { return }  // delivered after attach()
            if progress.addPurchasedHints(pack.hints, transaction: String(transaction.id)) {
                Track.hintPack("bought", pack: pack.signal)
            }
            await transaction.finish()
            return
        }
        if transaction.productID == Store.noAdsID {
            setOwned(transaction.revocationDate == nil)
            if transaction.revocationDate == nil && transaction.purchaseDate.timeIntervalSinceNow > -60 {
                Track.noAds("bought")
            }
        }
        await transaction.finish()
    }

    /// CI screenshots: `-noAdsOwned YES` shows an owner's screens even when the
    /// simulator reaches the App Store sandbox and finds no purchase.
    private static var debugOwned: Bool {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("-noAdsOwned")
        #else
        return false
        #endif
    }

    private func setOwned(_ owned: Bool) {
        noAds = owned || Store.debugOwned
        UserDefaults.standard.set(owned, forKey: Store.ownedKey)
    }
}
