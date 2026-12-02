import AppKit

/// Gedeelde neon-opbouw voor `RingLayer` en `PulseLayer`.
enum NeonRing {
    struct Layers {
        let glow: CAShapeLayer
        let tube: CAShapeLayer
        let core: CAShapeLayer
        let rim: CAShapeLayer?
        /// Onder → boven.
        var all: [CAShapeLayer] { [glow, tube, core] + (rim.map { [$0] } ?? []) }
    }

    /// Gloed, buis, kern en (optioneel) contrastrand, gecentreerd in `bounds`.
    static func makeLayers(size: RingSize, color: NSColor, contrastRim: Bool, in bounds: CGRect) -> Layers {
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
        let rim = contrastRim
            ? makeShape(ringPath(radius: size.diameter / 2 + size.lineWidth / 2 + 0.5),
                        stroke: NSColor.black.withAlphaComponent(0.25), width: 1)
            : nil
        return Layers(glow: glow, tube: tube, core: core, rim: rim)
    }
}
