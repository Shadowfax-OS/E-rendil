import AppKit

/// Vangt het sleepgebaar voor "Gebied kiezen". Tekent zelf niets: het live gat
/// wordt door de spotlight-lagen getoond. Zelfde mechaniek als `AnnotationView`:
/// alleen actief (hitTest, first responder, crosshair) tijdens het kiezen.
final class RegionPickerView: NSView {
    private let screenID: ScreenID
    private var dragStart: CGPoint?

    /// Live, in lokale coördinaten; `nil` zolang de sleep te klein is.
    var onDragChanged: ((ScreenID, CGRect?) -> Void)?
    var onDragEnded: ((ScreenID, CGRect?) -> Void)?
    var onEscape: (() -> Void)?

    var isActive = false {
        didSet {
            window?.invalidateCursorRects(for: self)
            if !isActive { dragStart = nil }
        }
    }

    init(screenID: ScreenID) {
        self.screenID = screenID
        super.init(frame: .zero)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override var acceptsFirstResponder: Bool { isActive }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func cursorUpdate(with event: NSEvent) {
        if isActive { NSCursor.crosshair.set() } else { super.cursorUpdate(with: event) }
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        isActive ? super.hitTest(point) : nil
    }

    override func keyDown(with event: NSEvent) {
        guard isActive else { super.keyDown(with: event); return }
        if event.keyCode == 53 { // ESC
            onEscape?()
        } else {
            super.keyDown(with: event)
        }
    }

    /// Sleep van `a` naar `b`, geklemd op `bounds` (scherm). `nil` zolang het resultaat kleiner is dan `minSize`.
    static func clampedPick(from a: CGPoint, to b: CGPoint, in bounds: CGRect) -> CGRect? {
        guard let raw = SpotlightGeometry.rect(fromDrag: a, to: b) else { return nil }
        let clipped = raw.intersection(bounds)
        guard !clipped.isNull, clipped.width >= SpotlightGeometry.minSize.width,
              clipped.height >= SpotlightGeometry.minSize.height else { return nil }
        return clipped
    }

    override func mouseDown(with event: NSEvent) {
        guard isActive else { return }
        window?.makeFirstResponder(self)
        dragStart = convert(event.locationInWindow, from: nil)
        onDragChanged?(screenID, nil)
    }

    override func mouseDragged(with event: NSEvent) {
        guard isActive, let start = dragStart else { return }
        let p = convert(event.locationInWindow, from: nil)
        onDragChanged?(screenID, Self.clampedPick(from: start, to: p, in: bounds))
    }

    override func mouseUp(with event: NSEvent) {
        guard isActive, let start = dragStart else { return }
        dragStart = nil
        let p = convert(event.locationInWindow, from: nil)
        onDragEnded?(screenID, Self.clampedPick(from: start, to: p, in: bounds))
    }
}
