import AppKit

/// Volschermcontainer (root-laag van een `PassthroughHostView`) met één rand-vorm rond het spotlight-gat:
/// ringkleur, `borderWidth`, `borderOpacity`, geen vulling.
final class SpotlightBorderLayer: CALayer {
    let shapeLayer = CAShapeLayer()
    private var lastColor: NSColor?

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
        // Spec §6.1: binnen het gat geen enkele laag. De lijn ligt daarom helemaal buiten het gat:
        // pad = gat, een halve lijnbreedte uitgezet (hoekstraal even veel groter).
        let half = SpotlightGeometry.borderWidth / 2
        let holeRadius = max(0, min(SpotlightGeometry.cornerRadius, min(hole.width, hole.height) / 2))
        let r = holeRadius + half
        shapeLayer.path = CGPath(roundedRect: hole.insetBy(dx: -half, dy: -half),
                                 cornerWidth: r, cornerHeight: r, transform: nil)
        if color != lastColor {
            lastColor = color
            shapeLayer.strokeColor = color.withAlphaComponent(SpotlightGeometry.borderOpacity).cgColor
        }
        shapeLayer.isHidden = false
    }
}
