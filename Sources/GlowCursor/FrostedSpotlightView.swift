import AppKit

/// Matglas-spotlight: een `NSVisualEffectView` (blur achter het venster) met een even-odd laagmasker
/// dat een scherp, afgerond gat uitspaart, plus een lichte zwarte dim (`SpotlightGeometry.frostedDim`)
/// die hetzelfde gat deelt. Neemt nooit muis-events op.
final class FrostedSpotlightView: NSVisualEffectView {
    private(set) var dimLayer = CALayer()
    private let blurMask = CAShapeLayer()
    private let dimMask = CAShapeLayer()
    private var lastHole: CGRect?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        blendingMode = .behindWindow
        material = .hudWindow
        state = .active
        wantsLayer = true

        blurMask.fillRule = .evenOdd
        dimMask.fillRule = .evenOdd
        layer?.mask = blurMask

        dimLayer.backgroundColor = NSColor.black.cgColor
        dimLayer.opacity = Float(SpotlightGeometry.frostedDim)
        dimLayer.mask = dimMask
        layer?.addSublayer(dimLayer)
        update(hole: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    /// Maskers zijn sublagen/maskers en erven contentsScale niet; propageer expliciet (Retina).
    func setContentsScale(_ scale: CGFloat) {
        blurMask.contentsScale = scale
        dimMask.contentsScale = scale
        dimLayer.contentsScale = scale
    }

    override func layout() {
        super.layout()
        update(hole: lastHole)
    }

    /// nil = alles matglas (geen gat); anders afgerond gat. Beide maskers in één transactie.
    func update(hole: CGRect?) {
        lastHole = hole
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        let b = bounds
        let path = SpotlightGeometry.holePath(screenBounds: b, hole: hole, cornerRadius: SpotlightGeometry.cornerRadius)
        for mask in [blurMask, dimMask] {
            mask.frame = b
            mask.path = path
        }
        dimLayer.frame = b
    }
}
