import SwiftUI

/// Draws the grid and reports taps on white cells.
struct BoardView: View {
    let board: Board
    let selected: Int?
    let showMistakes: Bool
    let onTap: (Int) -> Void

    var body: some View {
        let puzzle = board.puzzle
        GeometryReader { proxy in
            let side = min(proxy.size.width / CGFloat(puzzle.cols), proxy.size.height / CGFloat(puzzle.rows))
            let width = side * CGFloat(puzzle.cols)
            let height = side * CGFloat(puzzle.rows)
            let conflicts = board.conflicts()
            let highlighted = highlightedCells()
            Canvas { context, _ in
                for cell in 0..<puzzle.cellCount {
                    let rect = CGRect(x: CGFloat(puzzle.col(of: cell)) * side,
                                      y: CGFloat(puzzle.row(of: cell)) * side,
                                      width: side, height: side)
                    if puzzle.white[cell] {
                        drawWhite(cell, in: rect, side: side, context: &context,
                                  highlighted: highlighted, conflicts: conflicts)
                    } else {
                        drawBlock(cell, in: rect, side: side, context: &context)
                    }
                }
                var lines = Path()
                for r in 0...puzzle.rows {
                    lines.move(to: CGPoint(x: 0, y: CGFloat(r) * side))
                    lines.addLine(to: CGPoint(x: width, y: CGFloat(r) * side))
                }
                for c in 0...puzzle.cols {
                    lines.move(to: CGPoint(x: CGFloat(c) * side, y: 0))
                    lines.addLine(to: CGPoint(x: CGFloat(c) * side, y: height))
                }
                context.stroke(lines, with: .color(Theme.gridLine), lineWidth: 1)
            }
            .frame(width: width, height: height)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .contentShape(Rectangle())
            .gesture(SpatialTapGesture().onEnded { value in
                let col = Int(value.location.x / side)
                let row = Int(value.location.y / side)
                guard row >= 0, row < puzzle.rows, col >= 0, col < puzzle.cols else { return }
                let cell = row * puzzle.cols + col
                if puzzle.white[cell] { onTap(cell) }
            })
            .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
        .aspectRatio(CGFloat(puzzle.cols) / CGFloat(puzzle.rows), contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel(Text("Kakuro grid, \(puzzle.rows - 1) by \(puzzle.cols - 1)"))
    }

    private func highlightedCells() -> Set<Int> {
        guard let selected else { return [] }
        var out = Set<Int>()
        for run in board.puzzle.runs(through: selected) { out.formUnion(run.cells) }
        return out
    }

    private func drawWhite(_ cell: Int, in rect: CGRect, side: CGFloat, context: inout GraphicsContext,
                           highlighted: Set<Int>, conflicts: Set<Int>) {
        let fill: Color
        if cell == selected {
            fill = Theme.selected
        } else if highlighted.contains(cell) {
            fill = Theme.runTint
        } else {
            fill = Theme.paper
        }
        context.fill(Path(rect), with: .color(fill))

        let value = board.values[cell]
        if value != 0 {
            let color: Color
            if board.hinted.contains(cell) {
                color = Theme.hinted
            } else if conflicts.contains(cell) || (showMistakes && board.isWrong(cell)) {
                color = Theme.wrong
            } else {
                color = Theme.ink
            }
            let text = Text("\(value)")
                .font(.system(size: side * 0.58, weight: .semibold, design: .rounded))
                .foregroundColor(color)
            context.draw(text, at: CGPoint(x: rect.midX, y: rect.midY))
            return
        }
        let notes = board.notes[cell]
        guard notes != 0 else { return }
        for digit in Digits.list(notes) {
            let col = CGFloat((digit - 1) % 3)
            let row = CGFloat((digit - 1) / 3)
            let point = CGPoint(x: rect.minX + side * (0.2 + 0.3 * col),
                                y: rect.minY + side * (0.2 + 0.3 * row))
            let text = Text("\(digit)")
                .font(.system(size: side * 0.22, weight: .medium, design: .rounded))
                .foregroundColor(Theme.inkSoft)
            context.draw(text, at: point)
        }
    }

    private func drawBlock(_ cell: Int, in rect: CGRect, side: CGFloat, context: inout GraphicsContext) {
        context.fill(Path(rect), with: .color(Theme.block))
        let across = board.puzzle.acrossClue[cell]
        let down = board.puzzle.downClue[cell]
        guard across != nil || down != nil else { return }
        var diagonal = Path()
        diagonal.move(to: CGPoint(x: rect.minX, y: rect.minY))
        diagonal.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        context.stroke(diagonal, with: .color(Theme.clueText.opacity(0.45)), lineWidth: 1)
        let font = Font.system(size: side * 0.30, weight: .semibold, design: .rounded)
        if let across {
            context.draw(Text("\(across)").font(font).foregroundColor(Theme.clueText),
                         at: CGPoint(x: rect.minX + side * 0.70, y: rect.minY + side * 0.30))
        }
        if let down {
            context.draw(Text("\(down)").font(font).foregroundColor(Theme.clueText),
                         at: CGPoint(x: rect.minX + side * 0.30, y: rect.minY + side * 0.70))
        }
    }
}
