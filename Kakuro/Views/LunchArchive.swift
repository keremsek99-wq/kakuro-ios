import SwiftUI

/// Includes the current lunch and every earlier one, even on later laps.
struct LunchArchive: View {
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.dismiss) private var dismiss
    @State private var missingStars = false
    let play: (Int) -> Void

    private var current: Int { max(1, progress.state.level) }
    private var blocks: [Int] { Array((0...Restaurant.block(current)).reversed()) }

    private func numbers(block: Int) -> [Int] {
        let first = block * Restaurant.blockSize + 1
        let last = min(current, first + Restaurant.blockSize - 1)
        return (first...last).filter { number in
            !missingStars || (number < current && progress.stars(for: "L-\(number)") < 3)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    counterProgress
                    Picker("Archive", selection: $missingStars) {
                        Text("All").tag(false)
                        Text("Missing stars").tag(true)
                    }
                    .pickerStyle(.segmented)
                    if missingStars && blocks.allSatisfy({ numbers(block: $0).isEmpty }) {
                        Label("No missing stars", systemImage: "checkmark.seal.fill")
                            .foregroundStyle(Theme.tealEdge)
                            .padding(.vertical, 22)
                    }
                    LazyVStack(alignment: .leading, spacing: 22) {
                        ForEach(blocks, id: \.self) { block in
                            let items = numbers(block: block)
                            if !items.isEmpty { group(items, block: block) }
                        }
                    }
                }
                .padding(18)
            }
            .background(Theme.sand.ignoresSafeArea())
            .navigationTitle("Archive")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var counterProgress: some View {
        let stars = progress.totalStars
        let stage = Restaurant.stage(stars: stars)
        return VStack(alignment: .leading, spacing: 9) {
            HStack {
                Label("\(stars) stars", systemImage: "star.fill")
                    .font(Theme.title(19))
                Spacer()
                Label("\(stage)/\(Restaurant.milestones.count)", systemImage: "storefront.fill")
                    .font(Theme.body(15, weight: .bold))
            }
            .foregroundStyle(Theme.dark)
            if let next = Restaurant.milestones.first(where: { $0 > stars }) {
                let previous = Restaurant.milestones.last(where: { $0 <= stars }) ?? 0
                ProgressView(value: Double(stars - previous), total: Double(next - previous))
                    .tint(Theme.teal)
                Text("Counter upgrade at \(next) stars")
                    .font(Theme.body(14, weight: .semibold))
                    .foregroundStyle(Theme.soft)
            }
        }
        .padding(16)
        .background(Theme.cream, in: RoundedRectangle(cornerRadius: 18))
    }

    private func group(_ items: [Int], block: Int) -> some View {
        let first = block * Restaurant.blockSize + 1
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(Restaurant.street(first))
                    .font(Theme.title(19))
                Spacer()
                Text(verbatim: "\(first)–\(min(current, first + Restaurant.blockSize - 1))")
                    .font(Theme.body(14, weight: .bold))
            }
            .foregroundStyle(Theme.dark)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 52), spacing: 9)], spacing: 9) {
                ForEach(items, id: \.self) { number in
                    tile(number)
                }
            }
        }
    }

    private func tile(_ number: Int) -> some View {
        let stars = progress.stars(for: "L-\(number)")
        let active = number == current
        return Button { play(number) } label: {
            VStack(spacing: 4) {
                Text("\(number)").font(Theme.title(18)).lineLimit(1).minimumScaleFactor(0.72)
                if active {
                    Image(systemName: "play.fill").font(.system(size: 10))
                } else {
                    HStack(spacing: 2) {
                        ForEach(1...3, id: \.self) { index in
                            Image(systemName: index <= stars ? "star.fill" : "star")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(index <= stars ? Theme.brown : Theme.creamEdge)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 52)
        }
        .buttonStyle(ChunkyButtonStyle(fill: active ? Theme.coral : (stars == 3 ? Theme.yellow : Theme.cream),
                                       edge: active ? Theme.coralEdge : Theme.creamEdge,
                                       text: active ? .white : Theme.dark, radius: 13, depth: 4))
        .accessibilityLabel(active ? Text("Lunch \(number), play") : Text("Lunch \(number), served, \(stars) stars"))
    }
}
