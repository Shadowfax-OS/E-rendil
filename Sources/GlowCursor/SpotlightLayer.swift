import AppKit

final class SpotlightLayer: CALayer {
    private let maskShape = CAShapeLayer()

    var dimOpacity: CGFloat = 0.55 {
        didSet { updateOpacity() }
    }

    // maskShape is een sublaag en erft contentsScale niet; propageer expliciet (Retina).
    override var contentsScale: CGFloat {
        didSet { maskShape.contentsScale = contentsScale }
    }

    override init() {
        super.init()
        backgroundColor = NSColor.black.cgColor
        maskShape.fillRule = .evenOdd
        maskShape.contentsScale = contentsScale
        mask = maskShape
        updateOpacity()
    }

    override init(layer: Any) { super.init(layer: layer) }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    private func updateOpacity() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        opacity = Float(dimOpacity)
        CATransaction.commit()
    }

    /// nil = volledig dimmen (geen gat op dit scherm); anders afgerond rechthoekig gat.
    func update(hole: CGRect?) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        maskShape.frame = bounds
        maskShape.path = SpotlightGeometry.holePath(screenBounds: bounds, hole: hole,
                                                    cornerRadius: SpotlightGeometry.cornerRadius)
    }
}
