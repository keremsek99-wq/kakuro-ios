import SwiftUI

/// Each little plate mirrors a starred cell in reading order. A tap returns the
/// player to a useful plate without consuming a hint or changing their notes.
struct OrderRibbon: View {
    let order: RegularOrder
    let board: Board
    let onFocus: (Int?, String) -> Void

    var body: some View {
        if let progress = OrderProgress(order: order, board: board) {
            Button {
                onFocus(progress.focus, progress.message)
            } label: {
                HStack(spacing: 6) {
                    RegularFace(regular: order.guest)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(Theme.runTint))
                    VStack(alignment: .leading, spacing: 0) {
                        Text(verbatim: order.guest.name)
                            .font(Theme.body(12, weight: .bold))
                        HStack(spacing: 3) {
                            Image(systemName: order.run.across ? "arrow.right" : "arrow.down")
                                .font(.system(size: 12, weight: .heavy))
                            Text("\(order.run.sum)").font(Theme.title(16))
                        }
                    }
                    .fixedSize()
                    Spacer(minLength: 0)
                    plates(progress)
                    Spacer(minLength: 0)
                    HStack(spacing: 4) {
                        Text(progress.status)
                            .font(Theme.body(14, weight: .bold).monospacedDigit())
                            .lineLimit(1)
                            .minimumScaleFactor(0.68)
                        Image(systemName: symbol(progress.phase))
                            .font(.system(size: 14, weight: .bold))
                    }
                    .foregroundStyle(tint(progress.phase))
                }
                .padding(.leading, 4)
                .padding(.trailing, 11)
                .frame(maxWidth: .infinity)
                .frame(height: 42)
                .contentShape(Capsule())
            }
            .buttonStyle(ChunkyButtonStyle(radius: 21, depth: 2))
            .accessibilityLabel(Text(progress.spokenClue))
            .accessibilityValue(Text(verbatim: "\(progress.filled)/\(order.run.cells.count), \(progress.status)"))
            .accessibilityHint(Text(progress.message))
        }
    }

    @ViewBuilder
    private func plates(_ progress: OrderProgress) -> some View {
        if order.run.cells.count <= 4 {
            HStack(spacing: 3) {
                ForEach(order.run.cells, id: \.self) { cell in
                    let value = board.values[cell]
                    let locked = board.hinted.contains(cell)
                    ZStack {
                        Circle()
                            .fill(value == 0 ? Theme.cream : (locked ? Theme.dim : Theme.yellow))
                        Circle()
                            .strokeBorder(value == 0 ? Theme.creamEdge : Theme.brown, lineWidth: 1.2)
                        if value == 0 {
                            Image(systemName: "star.fill")
                                .foregroundStyle(Theme.yellowEdge)
                                .font(.system(size: 9, weight: .bold))
                        } else if locked {
                            Image(systemName: "lock.fill").font(.system(size: 10, weight: .bold))
                        } else {
                            Text("\(value)").font(Theme.title(13))
                        }
                    }
                    .frame(width: 20, height: 20)
                }
            }
            .fixedSize()
        } else {
            Text(verbatim: "\(progress.filled)/\(order.run.cells.count)")
                .font(Theme.body(15, weight: .bold).monospacedDigit())
        }
    }

    private func tint(_ phase: OrderProgress.Phase) -> Color {
        switch phase {
        case .open, .ready, .won: return Theme.tealEdge
        case .repeated, .tooMuch, .noMatch: return Theme.wrong
        case .missed: return Theme.coralEdge
        }
    }

    private func symbol(_ phase: OrderProgress.Phase) -> String {
        switch phase {
        case .open: return "scope"
        case .ready: return "arrow.right.circle.fill"
        case .won: return "checkmark.seal.fill"
        case .repeated, .tooMuch, .noMatch: return "exclamationmark.circle.fill"
        case .missed: return "lock.fill"
        }
    }
}
