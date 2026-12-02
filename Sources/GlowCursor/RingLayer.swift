import AppKit

/// Volschermcontainer (root-laag van een `PassthroughHostView`, dus niet zelf verplaatsen) met één
/// `ringGroup` die de neon-ring draagt: gloed, buis, kern en optionele contrastrand (onder → boven).
/// De groep wordt per frame alleen verplaatst; sublagen worden alleen bij wijziging opnieuw opgebouwd.
final class RingLayer: CALayer {
    private(set) var ringGroup = CALayer()
    private(set) var glowLayer = CAShapeLayer()
    private(set) var tubeLayer = CAShapeLayer()
    private(set) var coreLayer = CAShapeLayer()
    private(set) var rimLayer: CAShapeLayer?

    private struct Config: Equatable {
        let size: RingSize
        let color: NSColor
        let contrastRim: Bool
    }
    private var lastConfig: Config?

    override var contentsScale: CGFloat {
        didSet { applyScale() }
    }

    override init() {
        super.init()
        ringGroup.isHidden = true
        ringGroup.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        ringGroup.shouldRasterize = true
        addSublayer(ringGroup)
    }

    override init(layer: Any) { super.init(layer: layer) }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    /// Zijde van `ringGroup`; marge 3× glowRadius = 3σ van de Gaussiaanse gloed (de rasterized bitmap clipt op bounds).
    static func groupSide(for size: RingSize) -> CGFloat {
        size.diameter + 2 * (size.lineWidth + 3 * size.glowRadius) + 4
    }

    func configure(size: RingSize, color: NSColor, contrastRim: Bool) {
        let config = Config(size: size, color: color, contrastRim: contrastRim)
        if config == lastConfig { return }
        lastConfig = config

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }

        let side = Self.groupSide(for: size)
        let bounds = CGRect(x: 0, y: 0, width: side, height: side)
        ringGroup.bounds = bounds
        ringGroup.sublayers = nil

        let layers = NeonRing.makeLayers(size: size, color: color, contrastRim: contrastRim, in: bounds)
        glowLayer = layers[0]
        tubeLayer = layers[1]
        coreLayer = layers[2]
        rimLayer = layers.count > 3 ? layers[3] : nil
        layers.forEach { ringGroup.addSublayer($0) }
        applyScale()
    }

    /// Per frame: alleen positie (en zichtbaarheid). `nil` = verbergen.
    func move(to center: CGPoint?) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        guard let center else { ringGroup.isHidden = true; return }
        ringGroup.isHidden = false
        ringGroup.position = center
    }

    private func applyScale() {
        ringGroup.contentsScale = contentsScale
        ringGroup.rasterizationScale = contentsScale
        ringGroup.sublayers?.forEach { $0.contentsScale = contentsScale }
    }
}
