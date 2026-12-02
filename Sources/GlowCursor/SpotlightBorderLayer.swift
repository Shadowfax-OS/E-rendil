import AppKit

/// Volschermcontainer (root-laag van een `PassthroughHostView`) met één rand-vorm rond het spotlight-gat:
/// ringkleur, `borderWidth`, `borderOpacity`, geen vulling.
final class SpotlightBorderLayer: CALayer {
    private(set) var shapeLayer = CAShapeLayer()

    override var contentsScale: CGFloat {
        didSet { shapeLayer.contentsScale = contentsScale }
    }

    override init() {
        super.init()
        shapeLayer.fillColor = nil
        shapeLayer.lineWidth = SpotlightGeometry.borderWidth
        shapeLayer.isHidden = true
        addSublayer(shapeLayer)
    }

    override init(layer: Any) { super.init(layer: layer) }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    /// nil = rand verbergen (cursor op ander scherm / geen gat op dit scherm).
    func update(hole: CGRect?, color: NSColor) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        guard let hole else {
            shapeLayer.isHidden = true
            return
        }
        shapeLayer.frame = bounds
        let r = max(0, min(SpotlightGeometry.cornerRadius, min(hole.width, hole.height) / 2))
        shapeLayer.path = CGPath(roundedRect: hole, cornerWidth: r, cornerHeight: r, transform: nil)
        shapeLayer.strokeColor = color.withAlphaComponent(SpotlightGeometry.borderOpacity).cgColor
        shapeLayer.lineWidth = SpotlightGeometry.borderWidth
        shapeLayer.isHidden = false
    }
}
