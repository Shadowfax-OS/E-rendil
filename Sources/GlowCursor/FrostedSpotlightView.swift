import AppKit

/// Matglas-spotlight: plain container met twee schermvullende subviews (vorm uit Spike B):
/// (1) `NSVisualEffectView` (blur achter het venster) met even-odd laagmasker dat een scherp,
/// afgerond gat uitspaart, en (2) een zwarte dim-view op `SpotlightGeometry.frostedDim` met een eigen
/// masker voor hetzelfde gat. Neemt nooit muis-events op.
final class FrostedSpotlightView: NSView {
    let effectView = NSVisualEffectView()
    let dimView = NSView()
    private let blurMask = CAShapeLayer()
    private let dimMask = CAShapeLayer()
    private var lastHole: CGRect?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true

        effectView.blendingMode = .behindWindow
        effectView.material = .hudWindow
        effectView.state = .active
        effectView.wantsLayer = true
        effectView.frame = bounds
        effectView.autoresizingMask = [.width, .height]
        blurMask.fillRule = .evenOdd
        effectView.layer?.mask = blurMask
        addSubview(effectView)

        dimView.wantsLayer = true
        dimView.frame = bounds
        dimView.autoresizingMask = [.width, .height]
        dimView.layer?.backgroundColor = NSColor.black.cgColor
        dimView.layer?.opacity = Float(SpotlightGeometry.frostedDim)
        dimMask.fillRule = .evenOdd
        dimView.layer?.mask = dimMask
        addSubview(dimView)

        update(hole: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    /// Maskers erven contentsScale niet; propageer expliciet (Retina).
    func setContentsScale(_ scale: CGFloat) {
        blurMask.contentsScale = scale
        dimMask.contentsScale = scale
        dimView.layer?.contentsScale = scale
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
    }
}
