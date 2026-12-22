import SwiftUI

/// Keep all three goals in the same position, including on a one-star finish.
struct ServiceRewards: View {
    let result: ServiceResult
    let starsShown: Int

    var body: some View {
        HStack(alignment: .top, spacing: 4) {
            ForEach(ServiceResult.Goal.allCases, id: \.rawValue) { goal in
                let lit = result.visible(goal, starsShown: starsShown)
                VStack(spacing: 5) {
                    Image(systemName: lit ? "star.fill" : "star")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(lit ? Theme.yellow : Theme.creamEdge)
                        .scaleEffect(lit ? 1 : 0.84)
                        .animation(.spring(response: 0.3, dampingFraction: 0.45), value: lit)
                    Text(goal.title)
                        .font(Theme.body(13, weight: .bold))
                        .foregroundStyle(lit ? Theme.dark : Theme.soft)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.82)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(goal.title))
                .accessibilityValue(Text(result.achieved(goal) ? String(localized: "Earned") : String(localized: "Missed")))
            }
        }
    }
}

struct CounterReward: View {
    let stars: Int
    let stageUp: Bool
    let added: Int
    let open: () -> Void

    var body: some View {
        let current = Restaurant.stage(stars: stars)
        let next = Restaurant.milestones.first(where: { $0 > stars })
        let previous = Restaurant.milestones.last(where: { $0 <= stars }) ?? 0
        return Button(action: open) {
            HStack(spacing: 10) {
                Image(systemName: stageUp ? "gift.fill" : "storefront.fill")
                    .font(.system(size: 20, weight: .bold))
                VStack(alignment: .leading, spacing: 5) {
                    if stageUp {
                        Text("Counter upgraded!")
                            .font(Theme.body(13, weight: .bold))
                        Text(CounterStyle.upgrade(at: current))
                            .font(Theme.title(16))
                    } else if let next {
                        HStack(spacing: 6) {
                            Text(CounterStyle.upgrade(at: current + 1))
                                .font(Theme.body(14, weight: .bold))
                                .lineLimit(2)
                                .minimumScaleFactor(0.8)
                            Spacer(minLength: 2)
                            Text(verbatim: "\(stars)/\(next)")
                                .font(Theme.body(13, weight: .bold).monospacedDigit())
                                .fixedSize()
                        }
                        ProgressView(value: Double(stars - previous), total: Double(next - previous))
                            .tint(Theme.tealEdge)
                    } else {
                        Text("My counter").font(Theme.body(15, weight: .bold))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if added > 0 {
                    HStack(spacing: 2) {
                        Text(verbatim: "+\(added)")
                        Image(systemName: "star.fill")
                    }
                    .font(Theme.body(13, weight: .heavy))
                    .foregroundStyle(Theme.brownEdge)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text("\(added) stars"))
                }
                Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold))
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 10)
            .foregroundStyle(Theme.tealEdge)
            .background(Theme.teal.opacity(0.11), in: RoundedRectangle(cornerRadius: 14))
            .multilineTextAlignment(.leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text("My counter"))
    }
}
