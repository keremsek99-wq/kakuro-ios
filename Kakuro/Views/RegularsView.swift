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

    private func seat(_ regular: Regular) -> some View {
        let joined = regular.joinsAt <= served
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
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 190)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(joined ? Theme.cream : Color.white.opacity(0.5)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(joined
            ? Text(verbatim: "\(regular.name). \(regular.line)")
            : Text("Joins at \(regular.joinsAt) lunches"))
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
