import SwiftUI

/// A short bounce on plates that just changed and a ring on guests who just got full.
struct BoardPulse: Equatable {
    var plates: Set<Int>
    /// Runs (indices into `puzzle.runs`) whose guest just got full.
    var runs: Set<Int>
    var start: Date
    static let duration: TimeInterval = 0.45
}

/// The counter: cream plates to fill, and brown tiles where the guests wait with their totals.
struct BoardView: View {
    let board: Board
    let selected: Int?
    let showMistakes: Bool
    let onTap: (Int) -> Void
    /// Holding a plate notes every digit that fits.
    var onHold: (Int) -> Void = { _ in }
    var pulse: BoardPulse?
    var orderCells: Set<Int> = []

    @State private var pressCell: Int?
    @State private var held = false
    @State private var holdTask: Task<Void, Never>?
    @GestureState private var touching = false

    /// Gaps and the tile's bottom edge, as fractions of a tile's side. Big grids get
    /// tighter gaps so the plates themselves stay as large as possible.
    private var gapX: CGFloat { board.puzzle.cols >= 8 ? 0.06 : 0.10 }
    private var gapY: CGFloat { board.puzzle.cols >= 8 ? 0.12 : 0.18 }
    private static let lip: CGFloat = 0.08

    var body: some View {
        let puzzle = board.puzzle
        let cols = CGFloat(puzzle.cols)
        let rows = CGFloat(puzzle.rows)
        let unitsWide = cols + gapX * (cols - 1)
        let unitsTall = rows + gapY * (rows - 1) + BoardView.lip
        GeometryReader { proxy in
            let side = min(proxy.size.width / unitsWide, proxy.size.height / unitsTall)
            let stepX = side * (1 + gapX)
            let stepY = side * (1 + gapY)
            let conflicts = board.conflicts()
            let highlighted = highlightedCells()
            TimelineView(.animation(paused: pulse == nil)) { timeline in
                // 0...1 through the pulse, nil when none is running.
                let phase: CGFloat? = pulse.flatMap { pulse in
                    let t = timeline.date.timeIntervalSince(pulse.start) / BoardPulse.duration
                    return t >= 0 && t < 1 ? CGFloat(t) : nil
                }
                Canvas { context, _ in
                    for cell in 0..<puzzle.cellCount {
                        let rect = CGRect(x: CGFloat(puzzle.col(of: cell)) * stepX,
                                          y: CGFloat(puzzle.row(of: cell)) * stepY,
                                          width: side, height: side)
                        if puzzle.white[cell] {
                            var scale: CGFloat = 1
                            if let phase, let pulse, pulse.plates.contains(cell) {
                                scale = 1 + 0.14 * sin(.pi * min(1, phase * 1.6))
                            }
                            drawPlate(cell, in: rect.scaledAroundCenter(scale), side: side * scale, context: &context,
                                      highlighted: highlighted, conflicts: conflicts)
                        } else {
                            drawGuests(cell, in: rect, side: side, context: &context,
                                       ring: phase, ringRuns: pulse?.runs ?? [])
                        }
                    }
                }
            }
            .frame(width: side * unitsWide, height: side * unitsTall)
            .accessibilityChildren {
                // VoiceOver gets one button per plate, laid over the drawing.
                ZStack(alignment: .topLeading) {
                    ForEach(puzzle.whiteCells, id: \.self) { cell in
                        Color.clear
                            .frame(width: side, height: side)
                            .offset(x: CGFloat(puzzle.col(of: cell)) * stepX, y: CGFloat(puzzle.row(of: cell)) * stepY)
                            .accessibilityElement()
                            .accessibilityLabel(Text("Row \(puzzle.row(of: cell)), column \(puzzle.col(of: cell))"))
                            .accessibilityValue(Text(spokenValue(cell)))
                            .accessibilityAddTraits(cell == selected ? [.isButton, .isSelected] : .isButton)
                            .accessibilityAction { onTap(cell) }
                            .accessibilityActions {
                                if board.isEditable(cell), board.values[cell] == 0 {
                                    Button("Note every digit that fits") { onHold(cell) }
                                }
                            }
                    }
                }
                .frame(width: side * unitsWide, height: side * unitsTall, alignment: .topLeading)
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0)
                .updating($touching) { _, active, _ in active = true }
                .onChanged { value in
                    if let start = pressCell, cell(at: value.location, stepX: stepX, stepY: stepY) != start {
                        holdTask?.cancel()
                        held = true
                        return
                    }
                    guard pressCell == nil, !held else { return }
                    guard let cell = cell(at: value.startLocation, stepX: stepX, stepY: stepY) else { return }
                    pressCell = cell
                    guard board.isEditable(cell), board.values[cell] == 0 else { return }
                    holdTask = Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 450_000_000)
                        guard !Task.isCancelled, pressCell == cell, !held else { return }
                        held = true
                        onHold(cell)
                    }
                }
                .onEnded { value in
                    defer { resetPress() }
                    guard !held, let start = pressCell else { return }
                    // A drag that ends on another plate is not a tap.
                    if cell(at: value.location, stepX: stepX, stepY: stepY) == start { onTap(start) }
                })
            .onChange(of: touching) { _, active in
                if !active { resetPress() }
            }
            .onDisappear { resetPress() }
            .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
        .aspectRatio(unitsWide / unitsTall, contentMode: .fit)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Kakuro grid, \(puzzle.rows - 1) by \(puzzle.cols - 1)"))
    }

    private func resetPress() {
        holdTask?.cancel()
        holdTask = nil
        pressCell = nil
        held = false
    }

    /// What VoiceOver reads after the plate's place: its digit or notes, then each guest.
    private func spokenValue(_ cell: Int) -> String {
        var parts: [String] = []
        let value = board.values[cell]
        if value != 0 {
            parts.append("\(value)")
            if board.hinted.contains(cell) {
                parts.append(String(localized: "Hint, locked"))
            } else if board.conflicts().contains(cell) || (showMistakes && board.isWrong(cell)) {
                parts.append(String(localized: "wrong"))
            }
        } else if board.notes[cell] != 0 {
            let digits = Digits.list(board.notes[cell]).map(String.init).joined(separator: " ")
            parts.append(String(localized: "Notes \(digits)"))
        } else {
            parts.append(String(localized: "Empty"))
        }
        if orderCells.contains(cell) {
            parts.append(String(localized: "Regular’s order"))
        }
        for run in board.puzzle.runs(through: cell) {
            let guest = run.across
                ? String(localized: "Across, \(run.sum) in \(run.cells.count)")
                : String(localized: "Down, \(run.sum) in \(run.cells.count)")
            parts.append(board.isSatisfied(run) ? guest + ", " + String(localized: "full") : guest)
        }
        return parts.joined(separator: ". ")
    }

    private func cell(at point: CGPoint, stepX: CGFloat, stepY: CGFloat) -> Int? {
        let puzzle = board.puzzle
        let col = Int(point.x / stepX)
        let row = Int(point.y / stepY)
        guard point.x >= 0, point.y >= 0, row < puzzle.rows, col < puzzle.cols else { return nil }
        let cell = row * puzzle.cols + col
        return puzzle.white[cell] ? cell : nil
    }

    private func highlightedCells() -> Set<Int> {
        guard let selected else { return [] }
        var out = Set<Int>()
        for run in board.puzzle.runs(through: selected) { out.formUnion(run.cells) }
        return out
    }

    private func tile(_ rect: CGRect, side: CGFloat, fill: Color, edge: Color, context: inout GraphicsContext) {
        let radius = side * 0.2
        let under = rect.offsetBy(dx: 0, dy: side * BoardView.lip)
        context.fill(Path(roundedRect: under, cornerRadius: radius), with: .color(edge))
        context.fill(Path(roundedRect: rect, cornerRadius: radius), with: .color(fill))
    }

    private func drawPlate(_ cell: Int, in rect: CGRect, side: CGFloat, context: inout GraphicsContext,
                           highlighted: Set<Int>, conflicts: Set<Int>) {
        let fill = highlighted.contains(cell) ? Theme.runTint : Theme.cream
        tile(rect, side: side, fill: fill, edge: Theme.creamEdge, context: &context)
        if cell == selected {
            let inset = rect.insetBy(dx: 1.5, dy: 1.5)
            context.stroke(Path(roundedRect: inset, cornerRadius: side * 0.2), with: .color(Theme.coral), lineWidth: 3)
        }

        let value = board.values[cell]
        if orderCells.contains(cell) {
            // Keep the order badge clear of candidate notes and of the right-hand lock.
            let badge = CGPoint(x: rect.minX + side * 0.12, y: rect.minY + side * 0.12)
            let width = max(9, side * 0.24)
            let roundel = CGRect(x: badge.x - width / 2, y: badge.y - width / 2, width: width, height: width)
            context.fill(Path(ellipseIn: roundel), with: .color(Theme.brownEdge))
            let star = Text(Image(systemName: "star.fill"))
                .font(.system(size: width * 0.68, weight: .bold)).foregroundColor(Theme.yellow)
            context.draw(star, at: badge)
        }
        if value != 0 {
            let locked = board.hinted.contains(cell)
            let wrong = conflicts.contains(cell) || (showMistakes && board.isWrong(cell))
            let color: Color
            if locked {
                color = Theme.hinted
            } else if wrong {
                color = Theme.wrong
            } else {
                color = Theme.dark
            }
            let text = Text("\(value)")
                .font(.system(size: side * 0.6, weight: .heavy, design: .rounded))
                .foregroundColor(color)
            context.draw(text, at: CGPoint(x: rect.midX, y: rect.midY))
            // Shape as well as colour distinguishes a locked plate from a clash.
            if locked || wrong {
                let marker = Text(Image(systemName: locked ? "lock.fill" : "xmark"))
                    .font(.system(size: max(7, side * 0.19), weight: .black))
                    .foregroundColor(color)
                context.draw(marker, at: CGPoint(x: rect.minX + side * 0.8, y: rect.minY + side * 0.22))
            }
            return
        }
        let notes = board.notes[cell]
        guard notes != 0 else { return }
        for digit in Digits.list(notes) {
            let col = CGFloat((digit - 1) % 3)
            let row = CGFloat((digit - 1) / 3)
            let offset: CGFloat = orderCells.contains(cell) && digit == 1 ? 0.29 : 0.22
            let point = CGPoint(x: rect.minX + side * (offset + 0.28 * col),
                                y: rect.minY + side * (offset + 0.28 * row))
            let text = Text("\(digit)")
                .font(.system(size: side * 0.22, weight: .bold, design: .rounded))
                .foregroundColor(Theme.soft)
            context.draw(text, at: point)
        }
    }

    /// A brown tile with up to two guests: one for the run to its right, one for the run below.
    private func drawGuests(_ cell: Int, in rect: CGRect, side: CGFloat, context: inout GraphicsContext,
                            ring: CGFloat?, ringRuns: Set<Int>) {
        let puzzle = board.puzzle
        let across = puzzle.runs.firstIndex { $0.across && $0.clueCell == cell }
        let down = puzzle.runs.firstIndex { !$0.across && $0.clueCell == cell }
        guard across != nil || down != nil else { return }
        tile(rect, side: side, fill: Theme.brown, edge: Theme.brownEdge, context: &context)
        if across != nil, down != nil {
            var diagonal = Path()
            diagonal.move(to: CGPoint(x: rect.minX + side * 0.14, y: rect.minY + side * 0.14))
            diagonal.addLine(to: CGPoint(x: rect.maxX - side * 0.14, y: rect.maxY - side * 0.14))
            context.stroke(diagonal, with: .color(Theme.cream.opacity(0.3)), lineWidth: 1.5)
        }
        // On big grids the tiles are too small for a face: the number takes the room.
        let compact = side < 38
        if let ring {
            for index in [across, down].compactMap({ $0 }) where ringRuns.contains(index) {
                let grow = rect.insetBy(dx: -side * 0.35 * ring, dy: -side * 0.35 * ring)
                context.stroke(Path(roundedRect: grow, cornerRadius: side * 0.3),
                               with: .color(Theme.yellow.opacity(Double(1 - ring))), lineWidth: 4)
            }
        }
        if let across {
            drawGuest(run: across, faceAt: CGPoint(x: rect.minX + side * 0.36, y: rect.minY + side * 0.27),
                      numberAt: CGPoint(x: rect.minX + side * (compact ? 0.66 : 0.74), y: rect.minY + side * (compact ? 0.30 : 0.27)),
                      side: side, compact: compact, context: &context)
        }
        if let down {
            drawGuest(run: down, faceAt: CGPoint(x: rect.minX + side * 0.22, y: rect.minY + side * 0.74),
                      numberAt: CGPoint(x: rect.minX + side * (compact ? 0.34 : 0.60), y: rect.minY + side * (compact ? 0.70 : 0.74)),
                      side: side, compact: compact, context: &context)
        }
    }

    private func drawGuest(run index: Int, faceAt: CGPoint, numberAt: CGPoint, side: CGFloat,
                           compact: Bool, context: inout GraphicsContext) {
        let run = board.puzzle.runs[index]
        let full = board.isSatisfied(run)
        let mood: Guest.Mood = full ? .full : (board.isBroken(run) ? .upset : .hungry)
        if !compact {
            Guest.draw(in: &context, center: faceAt, radius: side * 0.17,
                       fur: Theme.fur[index % Theme.fur.count], mood: mood)
        }
        if full {
            let tag = CGRect(x: numberAt.x - side * 0.2, y: numberAt.y - side * 0.17,
                             width: side * 0.4, height: side * 0.34)
            context.fill(Path(roundedRect: tag, cornerRadius: side * 0.1), with: .color(Theme.yellow))
        }
        let text = Text("\(run.sum)")
            .font(.system(size: side * (compact ? 0.34 : 0.29), weight: .heavy, design: .rounded))
            .foregroundColor(full ? Theme.dark : (mood == .upset ? Theme.yellow : Theme.cream))
        context.draw(text, at: numberAt)
    }
}

private extension CGRect {
    func scaledAroundCenter(_ scale: CGFloat) -> CGRect {
        guard scale != 1 else { return self }
        let w = width * scale
        let h = height * scale
        return CGRect(x: midX - w / 2, y: midY - h / 2, width: w, height: h)
    }
}
