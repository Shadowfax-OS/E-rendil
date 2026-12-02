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

        func ringPath(radius: CGFloat) -> CGPath {
            CGPath(ellipseIn: CGRect(x: bounds.midX - radius, y: bounds.midY - radius,
                                     width: 2 * radius, height: 2 * radius), transform: nil)
        }
        func makeShape(_ path: CGPath, stroke: NSColor, width: CGFloat) -> CAShapeLayer {
            let l = CAShapeLayer()
            l.frame = bounds
            l.fillColor = nil
            l.path = path
            l.strokeColor = stroke.cgColor
            l.lineWidth = width
            return l
        }

        let ring = ringPath(radius: size.diameter / 2)

        let glow = makeShape(ring, stroke: color, width: 2 * size.lineWidth)
        glow.opacity = 0.7
        glow.shadowPath = ring.copy(strokingWithWidth: 2 * size.lineWidth, lineCap: .round,
                                    lineJoin: .round, miterLimit: 0)
        glow.shadowRadius = size.glowRadius
        glow.shadowOpacity = 1
        glow.shadowOffset = .zero
        glow.shadowColor = color.cgColor

        let tube = makeShape(ring, stroke: color, width: size.lineWidth)
        let core = makeShape(ring, stroke: NeonPalette.coreColor(for: color), width: 0.35 * size.lineWidth)

        glowLayer = glow
        tubeLayer = tube
        coreLayer = core
        ringGroup.addSublayer(glow)
        ringGroup.addSublayer(tube)
        ringGroup.addSublayer(core)

        if contrastRim {
            let rim = makeShape(ringPath(radius: size.diameter / 2 + size.lineWidth / 2 + 0.5),
                                stroke: NSColor.black.withAlphaComponent(0.25), width: 1)
            rimLayer = rim
            ringGroup.addSublayer(rim)
        } else {
            rimLayer = nil
        }
        applyScale()
        // Cache opnieuw laten opbouwen na een wijziging van de inhoud.
        ringGroup.shouldRasterize = false
        ringGroup.shouldRasterize = true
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
