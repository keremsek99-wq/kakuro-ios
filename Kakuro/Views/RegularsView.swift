import SwiftUI

/// Everyone who has a usual seat at Otto's counter, and who is still to come.
struct RegularsView: View {
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.dismiss) private var dismiss

    private var served: Int { progress.state.solvedCount }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if served >= Regulars.all[0].joinsAt {
                        TimelineView(.everyMinute) { _ in
                            orderBook(day: PackStore.dayString())
                        }
                    }
                    if let next = Regulars.next(served: served) {
                        Text("\(next.joinsAt - served) more lunches until the next regular.")
                            .font(Theme.body(15, weight: .semibold))
                            .foregroundStyle(Theme.soft)
                            .multilineTextAlignment(.center)
                    } else {
                        Text("Every regular has a seat. Otto is very proud.")
                            .font(Theme.body(15, weight: .semibold))
                            .foregroundStyle(Theme.soft)
                            .multilineTextAlignment(.center)
                    }
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        ForEach(Regulars.all) { regular in
                            seat(regular)
                        }
                    }
                }
                .padding(18)
            }
            .background(Theme.sand.ignoresSafeArea())
            .navigationTitle("Regulars")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func orderBook(day: String) -> some View {
        let stamps = progress.state.keepsakes
        let guest = Restaurant.weekGuest(day: day)
        let count = min(Restaurant.weekGoal, Restaurant.weekCount(day: day, keepsakes: stamps))
        let awards = Restaurant.badges(keepsakes: stamps)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                RegularFace(regular: guest).frame(width: 50, height: 50)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Weekly guest")
                        .font(Theme.body(13, weight: .bold))
                        .foregroundStyle(Theme.tealEdge)
                    Text(verbatim: guest.name).font(Theme.title(19))
                }
                Spacer()
                ForEach(0..<Restaurant.weekGoal, id: \.self) { step in
                    Image(systemName: step < count ? "checkmark.seal.fill" : "seal")
                        .font(.system(size: 21, weight: .bold))
                        .foregroundStyle(step < count ? Theme.tealEdge : Theme.brown)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityValue(Text("\(count)/\(Restaurant.weekGoal)"))
            Text(count == Restaurant.weekGoal ? String(localized: "Badge earned!") : String(localized: "Complete 3 orders by Sunday to earn a badge."))
                .font(Theme.body(15, weight: .bold))
                .fixedSize(horizontal: false, vertical: true)
            if let puzzle = PackStore.shared.daily(day),
               let order = RegularOrder.make(day: day, puzzle: puzzle, served: served) {
                Divider()
                HStack(spacing: 9) {
                    RegularFace(regular: order.guest).frame(width: 38, height: 38)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(order.label).font(Theme.body(15, weight: .heavy))
                        Text(stamps[day] == nil ? order.instruction : String(localized: "Order complete"))
                            .font(Theme.body(14, weight: .medium))
                            .foregroundStyle(Theme.soft)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            if !awards.isEmpty {
                Divider()
                Text("Weekly badges").font(Theme.title(16))
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(awards.indices, id: \.self) { i in
                            let winner = awards[i]
                            RegularFace(regular: winner)
                                .frame(width: 46, height: 46)
                                .background(Theme.yellow, in: Circle())
                                .overlay(alignment: .bottomTrailing) {
                                    Image(systemName: "rosette").foregroundStyle(Theme.coralEdge)
                                }
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel(Text(verbatim: winner.name))
                        }
                    }
                }
            }
        }
        .foregroundStyle(Theme.dark)
        .padding(16)
        .background(Theme.cream, in: RoundedRectangle(cornerRadius: 20))
    }

    private func seat(_ regular: Regular) -> some View {
        let joined = regular.joinsAt <= served
        let keepsakes = progress.state.keepsakes.values.filter { $0 == regular.id }.count
        return VStack(spacing: 6) {
            RegularFace(regular: regular, joined: joined)
                .frame(width: 76, height: 76)
            if joined {
                Text(verbatim: regular.name)
                    .font(Theme.title(18))
                    .foregroundStyle(Theme.dark)
            }
            Text(joined ? regular.line : String(localized: "Joins at \(regular.joinsAt) lunches"))
                .font(Theme.body(13, weight: .semibold))
                .foregroundStyle(Theme.soft)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if keepsakes > 0 {
                Label("\(keepsakes)", systemImage: "seal.fill")
                    .font(Theme.body(14, weight: .heavy))
                    .foregroundStyle(Theme.tealEdge)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 190)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(joined ? Theme.cream : Color.white.opacity(0.5)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(joined
            ? Text(verbatim: "\(regular.name). \(regular.line)")
            : Text("Joins at \(regular.joinsAt) lunches"))
        .accessibilityValue(Text("Orders completed · \(keepsakes)"))
    }
}

/// The moment a new regular sits down, shown on the solved card.
struct NewRegularBanner: View {
    let regular: Regular

    var body: some View {
        HStack(spacing: 10) {
            RegularFace(regular: regular)
                .frame(width: 52, height: 52)
            VStack(alignment: .leading, spacing: 1) {
                Text("New regular: \(regular.name)")
                    .font(Theme.body(15, weight: .heavy))
                    .foregroundStyle(Theme.dark)
                Text(regular.line)
                    .font(Theme.body(13, weight: .semibold))
                    .foregroundStyle(Theme.soft)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.yellow.opacity(0.35)))
        .accessibilityElement(children: .combine)
    }
}
