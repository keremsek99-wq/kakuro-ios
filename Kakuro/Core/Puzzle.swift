import Foundation

enum Tier: String, Codable, CaseIterable {
    case intro, easy, medium, hard

    var label: String {
        switch self {
        case .intro: return String(localized: "Warm-up")
        case .easy: return String(localized: "Easy")
        case .medium: return String(localized: "Medium")
        case .hard: return String(localized: "Hard")
        }
    }
}

/// A straight line of white cells that must hold distinct digits adding up to `sum`.
struct Run: Hashable {
    /// Grid indices in reading order.
    let cells: [Int]
    let sum: Int
    let across: Bool
    /// The block that shows this run's clue: left of an across run, above a down run.
    let clueCell: Int
}

/// One Kakuro puzzle. Row 0 and column 0 are blocks, so every run has a clue cell.
struct Puzzle: Identifiable {
    let id: String
    let tier: Tier
    let rows: Int
    let cols: Int
    /// rows x cols, true for a cell the player fills.
    let white: [Bool]
    /// rows x cols, 0 for blocks.
    let solution: [Int]
    let runs: [Run]
    /// Per cell: index into `runs`, or -1 for blocks.
    let acrossRun: [Int]
    let downRun: [Int]
    /// Clue cell -> sum of the run to its right / below it.
    let acrossClue: [Int: Int]
    let downClue: [Int: Int]

    var cellCount: Int { rows * cols }
    var whiteCount: Int { white.filter { $0 }.count }
    var whiteCells: [Int] { white.indices.filter { white[$0] } }

    func row(of cell: Int) -> Int { cell / cols }
    func col(of cell: Int) -> Int { cell % cols }

    /// The one or two runs through a white cell, across first.
    func runs(through cell: Int) -> [Run] {
        guard cell >= 0, cell < cellCount, white[cell] else { return [] }
        return [acrossRun[cell], downRun[cell]].filter { $0 >= 0 }.map { runs[$0] }
    }

    /// `mask`: one string per row, "." white and "#" block. `solution`: the digits of
    /// the white cells in reading order. Returns nil when the two do not describe a
    /// legal grid (a run shorter than 2 or longer than 9, a repeated digit in a run).
    init?(id: String, tier: Tier, rows: Int, cols: Int, mask: [String], solution text: String) {
        guard rows >= 3, cols >= 3, mask.count == rows else { return nil }
        var white: [Bool] = []
        for line in mask {
            let chars = Array(line)
            guard chars.count == cols else { return nil }
            white.append(contentsOf: chars.map { $0 == "." })
        }
        let digits = text.compactMap { $0.wholeNumberValue }
        guard digits.count == text.count,
              digits.count == white.filter({ $0 }).count,
              digits.allSatisfy({ $0 >= 1 && $0 <= 9 }) else { return nil }
        var solution = [Int](repeating: 0, count: rows * cols)
        var next = 0
        for cell in 0..<(rows * cols) where white[cell] {
            solution[cell] = digits[next]
            next += 1
        }

        var runs: [Run] = []
        var acrossRun = [Int](repeating: -1, count: rows * cols)
        var downRun = [Int](repeating: -1, count: rows * cols)
        var acrossClue: [Int: Int] = [:]
        var downClue: [Int: Int] = [:]

        for r in 0..<rows {
            var c = 0
            while c < cols {
                guard white[r * cols + c] else {
                    c += 1
                    continue
                }
                let start = c
                while c < cols, white[r * cols + c] { c += 1 }
                let cells = (start..<c).map { r * cols + $0 }
                guard start > 0, cells.count >= 2, cells.count <= 9 else { return nil }
                let values = cells.map { solution[$0] }
                guard Set(values).count == values.count else { return nil }
                let clue = r * cols + start - 1
                let sum = values.reduce(0, +)
                for cell in cells { acrossRun[cell] = runs.count }
                acrossClue[clue] = sum
                runs.append(Run(cells: cells, sum: sum, across: true, clueCell: clue))
            }
        }
        for c in 0..<cols {
            var r = 0
            while r < rows {
                guard white[r * cols + c] else {
                    r += 1
                    continue
                }
                let start = r
                while r < rows, white[r * cols + c] { r += 1 }
                let cells = (start..<r).map { $0 * cols + c }
                guard start > 0, cells.count >= 2, cells.count <= 9 else { return nil }
                let values = cells.map { solution[$0] }
                guard Set(values).count == values.count else { return nil }
                let clue = (start - 1) * cols + c
                let sum = values.reduce(0, +)
                for cell in cells { downRun[cell] = runs.count }
                downClue[clue] = sum
                runs.append(Run(cells: cells, sum: sum, across: false, clueCell: clue))
            }
        }

        self.id = id
        self.tier = tier
        self.rows = rows
        self.cols = cols
        self.white = white
        self.solution = solution
        self.runs = runs
        self.acrossRun = acrossRun
        self.downRun = downRun
        self.acrossClue = acrossClue
        self.downClue = downClue
    }
}

/// Digit sets as bit masks: bit 0 is digit 1, bit 8 is digit 9.
enum Digits {
    static let all: UInt16 = 0x1FF

    static func bit(_ digit: Int) -> UInt16 { 1 << UInt16(digit - 1) }

    static func list(_ mask: UInt16) -> [Int] {
        (1...9).filter { mask & bit($0) != 0 }
    }

    static func isSingle(_ mask: UInt16) -> Bool { mask != 0 && mask & (mask - 1) == 0 }

    /// The digit of a single-bit mask.
    static func single(_ mask: UInt16) -> Int { mask.trailingZeroBitCount + 1 }

    /// Every set of `length` distinct digits adding up to `sum`.
    static func combos(length: Int, sum: Int) -> [UInt16] {
        table[length * 100 + sum] ?? []
    }

    private static let table: [Int: [UInt16]] = {
        var out: [Int: [UInt16]] = [:]
        for mask in UInt16(1)...all {
            let digits = list(mask)
            guard digits.count >= 2 else { continue }
            out[digits.count * 100 + digits.reduce(0, +), default: []].append(mask)
        }
        return out
    }()
}

/// The JSON shape written by pipeline/build_packs.py.
struct PuzzleRecord: Decodable {
    let n: Int?
    let date: String?
    let tier: String
    let r: Int
    let c: Int
    let mask: [String]
    let sol: String

    func puzzle() -> Puzzle? {
        guard let tier = Tier(rawValue: tier) else { return nil }
        let id: String
        if let date {
            id = "D-\(date)"
        } else {
            id = "L-\(n ?? 0)"
        }
        return Puzzle(id: id, tier: tier, rows: r, cols: c, mask: mask, solution: sol)
    }
}

struct LevelPackFile: Decodable {
    let version: Int
    let levels: [PuzzleRecord]
}

struct DailyPackFile: Decodable {
    let version: Int
    let days: [PuzzleRecord]
}
