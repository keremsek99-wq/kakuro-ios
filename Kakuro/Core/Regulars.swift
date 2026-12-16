import Foundation

/// Guests who keep coming back. One joins the counter at each milestone of lunches served,
/// so the long ladder has something to collect along the way.
struct Regular: Identifiable, Equatable {
    enum Accessory: CaseIterable {
        case none, glasses, bow, beanie, flower, scarf, cap, headphones, crown
    }

    let id: Int
    let name: String
    /// Index into the guests' fur colours.
    let fur: Int
    let accessory: Accessory
    /// Lunches served (ladder and dailies together) when this guest joins.
    let joinsAt: Int

    /// What they say when they sit down. Kept here so every language has the same twelve.
    var line: String {
        switch id {
        case 1: return String(localized: "Same as yesterday, please. Exactly the same.")
        case 2: return String(localized: "I count my peas. Every single one.")
        case 3: return String(localized: "Big appetite, small plates. Don't ask.")
        case 4: return String(localized: "I'll know it's right when it adds up.")
        case 5: return String(localized: "Never two of the same thing. House rule.")
        case 6: return String(localized: "I take the window seat and do the sums in my head.")
        case 7: return String(localized: "Seventeen in two? Eight and nine. Always.")
        case 8: return String(localized: "I came for the soup. I stay for the arithmetic.")
        case 9: return String(localized: "One plate, one digit, no fuss.")
        case 10: return String(localized: "Hard lunches are the best lunches.")
        case 11: return String(localized: "Otto, you remembered my order!")
        default: return String(localized: "Two hundred and fifty lunches. Who's counting? I am.")
        }
    }
}

enum Regulars {
    static let all: [Regular] = [
        Regular(id: 1, name: "Pip", fur: 0, accessory: .none, joinsAt: 5),
        Regular(id: 2, name: "Mabel", fur: 2, accessory: .glasses, joinsAt: 10),
        Regular(id: 3, name: "Bruno", fur: 5, accessory: .beanie, joinsAt: 20),
        Regular(id: 4, name: "Juno", fur: 1, accessory: .bow, joinsAt: 30),
        Regular(id: 5, name: "Tiko", fur: 3, accessory: .cap, joinsAt: 45),
        Regular(id: 6, name: "Wren", fur: 4, accessory: .scarf, joinsAt: 60),
        Regular(id: 7, name: "Olive", fur: 3, accessory: .flower, joinsAt: 80),
        Regular(id: 8, name: "Hugo", fur: 5, accessory: .glasses, joinsAt: 100),
        Regular(id: 9, name: "Nell", fur: 1, accessory: .headphones, joinsAt: 125),
        Regular(id: 10, name: "Bao", fur: 0, accessory: .beanie, joinsAt: 150),
        Regular(id: 11, name: "Rosa", fur: 2, accessory: .flower, joinsAt: 200),
        Regular(id: 12, name: "Felix", fur: 4, accessory: .crown, joinsAt: 250)
    ]

    static func joined(served: Int) -> [Regular] { all.filter { $0.joinsAt <= served } }

    static func next(served: Int) -> Regular? { all.first { $0.joinsAt > served } }

    /// Guests who joined when the count went from `before` to `after`.
    static func newcomers(before: Int, after: Int) -> [Regular] {
        all.filter { $0.joinsAt > before && $0.joinsAt <= after }
    }
}
