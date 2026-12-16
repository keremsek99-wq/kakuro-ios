import SwiftUI

/// More hints: a rewarded ad, or a pack.
struct HintShopView: View {
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var store: Store
    @ObservedObject private var ads = Ads.shared
    @Environment(\.dismiss) private var dismiss
    @State private var note: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("You have \(progress.state.hints) hints.")
                        .font(Theme.body(17))
                        .foregroundStyle(Theme.ink)
                    Text("A hint fills one plate and explains why it has to be that digit.")
                        .font(Theme.body(15))
                        .foregroundStyle(Theme.inkSoft)

                    if ads.configured {
                        Button {
                            watch()
                        } label: {
                            row(icon: "play.rectangle.fill",
                                title: String(localized: "Watch an ad"),
                                detail: String(localized: "+\(ProgressStore.rewardedHints) hints"))
                        }
                        .buttonStyle(CardButtonStyle())
                        .disabled(!ads.rewardedReady || !progress.canWatchForHints())
                        .opacity(ads.rewardedReady && progress.canWatchForHints() ? 1 : 0.5)
                    }

                    ForEach(HintPack.allCases) { pack in
                        Button {
                            Task { await store.buy(pack) }
                        } label: {
                            row(icon: "lightbulb.fill",
                                title: String(localized: "\(pack.hints) hints"),
                                detail: store.price(of: pack) ?? "…")
                        }
                        .buttonStyle(CardButtonStyle())
                        .disabled(store.buyingPack != nil)
                    }

                    if let text = note ?? store.message {
                        Text(text)
                            .font(Theme.body(14))
                            .foregroundStyle(Theme.inkSoft)
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Hints")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task { await store.refresh() }
        }
        .presentationDetents([.medium, .large])
    }

    private func row(icon: String, title: String, detail: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 22))
                .foregroundStyle(Theme.accent)
                .frame(width: 30)
            Text(title)
                .font(Theme.body(17, weight: .semibold))
                .foregroundStyle(Theme.ink)
            Spacer()
            Text(detail)
                .font(Theme.body(16, weight: .medium))
                .foregroundStyle(Theme.inkSoft)
        }
    }

    private func watch() {
        note = nil
        Ads.shared.showRewarded { result in
            Track.rewarded(result.rawValue)
            switch result {
            case .earned:
                progress.addRewardedHints()
            case .closed:
                note = String(localized: "The ad was closed early, so no hints this time.")
            case .unavailable:
                note = String(localized: "No ad is ready right now. Try again in a moment.")
            }
        }
    }
}

/// The one-time purchase that turns interstitials off.
struct NoAdsView: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("No more ads between puzzles")
                    .font(Theme.title(26))
                    .foregroundStyle(Theme.ink)
                Text("One purchase, yours for good on every device with this Apple ID. Ads you choose to watch for extra hints stay available.")
                    .font(Theme.body(16))
                    .foregroundStyle(Theme.inkSoft)
                if store.noAds {
                    Label("Ads are off.", systemImage: "checkmark.circle.fill")
                        .font(Theme.body(17, weight: .semibold))
                        .foregroundStyle(Theme.good)
                } else {
                    Button(store.removeAdsTitle) {
                        Task { await store.buy() }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(store.busy)
                    Button(String(localized: "Restore purchase")) {
                        Task { await store.restore() }
                    }
                    .font(Theme.body(16, weight: .medium))
                    .foregroundStyle(Theme.accent)
                    .disabled(store.busy)
                }
                if let message = store.message {
                    Text(message)
                        .font(Theme.body(14))
                        .foregroundStyle(Theme.inkSoft)
                }
                Spacer()
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task { await store.refresh() }
        }
        .presentationDetents([.medium])
    }
}

struct SettingsView: View {
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var showTrackingHelp = false
    @State private var showNotificationHelp = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Show wrong digits in red", isOn: Binding(
                        get: { progress.state.showMistakes },
                        set: { progress.setShowMistakes($0) }))
                } footer: {
                    Text("Off: only repeats and wrong sums are marked, as on paper.")
                }
                Section {
                    Toggle("Jump to the next plate", isOn: Binding(
                        get: { progress.state.autoAdvance },
                        set: { progress.setAutoAdvance($0) }))
                    Toggle("Sounds", isOn: Binding(
                        get: { progress.state.sound },
                        set: { progress.setSound($0); Sounds.enabled = $0 }))
                }
                Section {
                    Toggle("Daily special reminder", isOn: Binding(
                        get: { progress.state.reminders },
                        set: { on in
                            guard on else {
                                progress.setReminders(false)
                                progress.refreshReminders()
                                return
                            }
                            Task {
                                if await Reminders.requestPermission() {
                                    progress.setReminders(true)
                                    progress.refreshReminders()
                                } else {
                                    showNotificationHelp = true
                                }
                            }
                        }))
                } footer: {
                    Text("One nudge in the evening, only on days the special is still waiting.")
                }
                Section {
                    Button("Leaderboards") { GameCenter.shared.showLeaderboards() }
                }
                Section {
                    Button("Restore purchase") {
                        Task { await store.restore() }
                    }
                    Button("Ad privacy choices") {
                        Ads.shared.openPrivacyChoices { showTrackingHelp = true }
                    }
                    if let message = store.message {
                        Text(message).foregroundStyle(Theme.inkSoft)
                    }
                }
                Section {
                    LabeledContent("Version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .alert("Notifications are off", isPresented: $showNotificationHelp) {
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                Button("OK", role: .cancel) {}
            } message: {
                Text("Turn on notifications for Otto's Counter in iOS Settings to get the reminder.")
            }
            .alert("Ad tracking", isPresented: $showTrackingHelp) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("You can change tracking for this app in iOS Settings, under Privacy & Security, Tracking.")
            }
        }
    }
}
