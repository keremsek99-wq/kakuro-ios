import SwiftUI

private extension CounterStyle {
    func tint(block: Int) -> Color {
        switch self {
        case .district: return [Theme.coral, Theme.teal, Theme.brown, Theme.coralEdge][block % 4]
        case .mint: return Color(uiColor: UIColor(hex: 0x139B80))
        case .blueberry: return Color(uiColor: UIColor(hex: 0x3474BB))
        case .cherry: return Color(uiColor: UIColor(hex: 0xCB3854))
        case .lavender: return Color(uiColor: UIColor(hex: 0x8056B7))
        case .honey: return Color(uiColor: UIColor(hex: 0xEC931B))
        }
    }
}

/// Seeded sessions ignore the real preference and never change it.
private struct AwningPreference: DynamicProperty {
    @AppStorage("counter.awning.v1") private var raw = CounterStyle.district.rawValue

    @MainActor func value(stars: Int) -> CounterStyle {
        guard !Ads.screenshotMode, !Ads.runningTests else { return .district }
        return CounterStyle.resolved(raw: raw, stars: stars)
    }

    @MainActor func apply(_ choice: CounterStyle, stars: Int) {
        guard !Ads.screenshotMode, !Ads.runningTests, stars >= choice.requiredStars else { return }
        raw = choice.rawValue
    }
}

struct CounterPin: View {
    let block: Int
    let stars: Int
    let visitor: Regular?
    let mapSize: CGSize
    let open: () -> Void
    private var preference = AwningPreference()

    init(block: Int, stars: Int, visitor: Regular?, mapSize: CGSize, open: @escaping () -> Void) {
        self.block = block
        self.stars = stars
        self.visitor = visitor
        self.mapSize = mapSize
        self.open = open
    }

    var body: some View {
        let width = min(mapSize.width * 0.34, mapSize.height * (mapSize.height < 255 ? 0.25 : 0.34))
        let goal = CounterStyle.nextGoal(stars: stars)
        let progress = goal.map { "\(stars)/\($0)" } ?? "\(stars)"
        let style = preference.value(stars: stars)
        return Button(action: open) {
            VStack(spacing: 1) {
                HStack(spacing: 4) {
                    Image(systemName: "star.fill").foregroundStyle(Theme.yellowEdge)
                    Text(verbatim: progress).monospacedDigit()
                    Image(systemName: "paintbrush.fill").foregroundStyle(Theme.tealEdge)
                }
                .font(Theme.body(13, weight: .heavy))
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .foregroundStyle(Theme.dark)
                .padding(.horizontal, 8)
                .frame(maxWidth: mapSize.width * 0.35, minHeight: 23)
                .background(Capsule().fill(.white))
                .background(Capsule().fill(Theme.creamEdge).offset(y: 2))
                CounterIllustration(stage: Restaurant.stage(stars: stars), accent: style.tint(block: block), visitor: visitor)
                    .frame(width: width, height: width * 0.78)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("My counter"))
        .accessibilityValue(Text("\(stars) stars"))
    }
}

struct CounterWorkshop: View {
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var previewNext = false
    @State private var swatch: CounterStyle?
    private var preference = AwningPreference()

    init() {}

    private var stars: Int { progress.totalStars }
    private var block: Int { Restaurant.block(progress.state.level) }
    private var stage: Int { Restaurant.stage(stars: stars) }
    private var goal: Int? { CounterStyle.nextGoal(stars: stars) }
    private var previewStage: Int { stage + (previewNext && goal != nil ? 1 : 0) }
    private var applied: CounterStyle { preference.value(stars: stars) }
    private var selected: CounterStyle { swatch ?? applied }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if goal != nil {
                        Picker("My counter", selection: $previewNext) {
                            Text("Current").tag(false)
                            Text("Next upgrade").tag(true)
                        }
                        .pickerStyle(.segmented)
                    }
                    preview
                    colors
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
            .background(Theme.sand.ignoresSafeArea())
            .navigationTitle("My counter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var preview: some View {
        VStack(spacing: 0) {
            ZStack {
                StreetArt.sky(block: block)
                StreetArt(block: block, road: [])
                CounterIllustration(stage: previewStage, accent: selected.tint(block: block),
                                    visitor: Regulars.joined(served: progress.state.solvedCount).last)
                    .frame(width: 220, height: 172)
                    .padding(.top, 14)
                    .accessibilityHidden(true)
            }
            .frame(height: 210)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: selected)
            VStack(alignment: .leading, spacing: 9) {
                HStack {
                    Text(CounterStyle.upgrade(at: previewStage)).font(Theme.title(20))
                    Spacer(minLength: 6)
                    Label("\(previewStage)/\(Restaurant.milestones.count)", systemImage: "storefront.fill")
                        .font(Theme.body(14, weight: .heavy))
                        .foregroundStyle(Theme.tealEdge)
                        .fixedSize()
                }
                if let goal {
                    let previous = Restaurant.milestones.last(where: { $0 <= stars }) ?? 0
                    ProgressView(value: Double(stars - previous), total: Double(goal - previous))
                        .tint(Theme.tealEdge)
                    HStack {
                        if !previewNext {
                            Text(CounterStyle.upgrade(at: stage + 1))
                        } else {
                            Text("Next upgrade")
                        }
                        Spacer(minLength: 4)
                        Image(systemName: "star.fill").foregroundStyle(Theme.yellowEdge)
                        Text(verbatim: "\(stars) / \(goal)").monospacedDigit().fixedSize()
                    }
                    .font(Theme.body(15, weight: .bold))
                    .foregroundStyle(Theme.soft)
                } else {
                    Label("\(stars) stars", systemImage: "star.fill")
                        .font(Theme.body(15, weight: .bold))
                }
            }
            .padding(16)
        }
        .foregroundStyle(Theme.dark)
        .background(Theme.cream)
        .clipShape(RoundedRectangle(cornerRadius: 21))
        .background(RoundedRectangle(cornerRadius: 21).fill(Theme.creamEdge).offset(y: 4))
    }

    private var colors: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Awning").font(Theme.title(20))
                Spacer(minLength: 6)
                Text(selected.title).font(Theme.body(15, weight: .bold)).foregroundStyle(Theme.soft)
            }
            .padding(.horizontal, 5)
            HStack(spacing: 4) {
                ForEach(CounterStyle.allCases, id: \.self) { style in
                    colorButton(style)
                }
            }
            if selected.requiredStars > stars {
                Label(String(localized: "Unlocks at \(selected.requiredStars) stars"), systemImage: "lock.fill")
                    .font(Theme.body(16, weight: .bold))
                    .frame(minHeight: 48)
                    .multilineTextAlignment(.center)
            } else if selected == applied {
                Label("In use", systemImage: "checkmark.circle.fill")
                    .font(Theme.body(16, weight: .bold))
                    .foregroundStyle(Theme.tealEdge)
                    .frame(minHeight: 48)
            } else {
                Button {
                    preference.apply(selected, stars: stars)
                    Feedback.placed()
                } label: {
                    Text("Use this awning")
                        .font(Theme.body(17, weight: .heavy))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(ChunkyButtonStyle(fill: Theme.tealEdge, edge: Theme.dark, text: .white, depth: 4))
            }
            Text("You keep all your stars.")
                .font(Theme.body(14, weight: .semibold))
                .foregroundStyle(Theme.soft)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 16)
        .foregroundStyle(Theme.dark)
        .background(Theme.cream, in: RoundedRectangle(cornerRadius: 21))
        .background(RoundedRectangle(cornerRadius: 21).fill(Theme.creamEdge).offset(y: 4))
    }

    private func colorButton(_ style: CounterStyle) -> some View {
        let locked = style.requiredStars > stars
        let symbol = locked ? "lock.fill" : (style == .district ? "map.fill" : "checkmark")
        let status = locked ? String(localized: "Unlocks at \(style.requiredStars) stars")
            : (style == applied ? String(localized: "In use") : "")
        return Button {
            swatch = style
            Feedback.selected()
        } label: {
            ZStack {
                Circle().fill(style.tint(block: block)).padding(5)
                if style == selected {
                    Circle().strokeBorder(Theme.dark, lineWidth: 2.5)
                }
                if locked || style == applied || style == .district {
                    Image(systemName: symbol)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                        .shadow(color: Theme.dark.opacity(0.5), radius: 1)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(style.title))
        .accessibilityValue(Text(status))
        .accessibilityAddTraits(selected == style ? .isSelected : [])
    }
}
