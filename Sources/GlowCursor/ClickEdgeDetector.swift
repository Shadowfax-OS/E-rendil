import Foundation

/// Zet per tick de `NSEvent.pressedMouseButtons`-bitmask om in klikken (alleen los → ingedrukt).
/// Bit 0 = links, bit 1 = rechts. De eerste feed na aanmaken of `reset()` seedt alleen,
/// zodat een al ingedrukte knop bij het starten van de tracker geen spookklik geeft.
struct ClickEdgeDetector {
    enum Click: Equatable { case left, right }

    private var previous: Int?

    mutating func feed(pressedButtons: Int) -> [Click] {
        defer { previous = pressedButtons }
        guard let previous else { return [] }
        let newly = pressedButtons & ~previous
        var clicks: [Click] = []
        if newly & 1 != 0 { clicks.append(.left) }
        if newly & 2 != 0 { clicks.append(.right) }
        return clicks
    }

    mutating func reset() { previous = nil }
}
