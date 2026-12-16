import UIKit

/// Haptics for the board. Quiet by design: one tick per action, a stronger one for wins.
@MainActor
enum Feedback {
    private static let select = UISelectionFeedbackGenerator()
    private static let tap = UIImpactFeedbackGenerator(style: .light)
    private static let thud = UIImpactFeedbackGenerator(style: .medium)
    private static let notify = UINotificationFeedbackGenerator()

    static func selected() { select.selectionChanged() }
    static func placed() {
        tap.impactOccurred()
        Sounds.play(.place)
    }
    static func notes() { thud.impactOccurred(intensity: 0.6) }
    /// A guest's plates add up.
    static func guestFull() {
        notify.notificationOccurred(.success)
        Sounds.play(.full)
    }
    /// A repeat or a wrong total appeared.
    static func clash() {
        notify.notificationOccurred(.warning)
        Sounds.play(.clash)
    }
    static func solved() {
        notify.notificationOccurred(.success)
        Sounds.play(.solved)
    }
}
