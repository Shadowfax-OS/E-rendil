import AppKit

/// Volschermcontainer (root-laag van een `PassthroughHostView`, dus niet zelf verplaatsen) voor klikpulsen:
/// per puls een groep met de neon-ring (zonder rand) die expliciet wordt geschaald en uitgefade.
final class PulseLayer: CALayer {
    // Waarden uit shared/glowcursor-tokens.json (`clickPulse`); TokensTests bewaakt dat.
    static let duration: CFTimeInterval = 0.38
    static let startScale: CGFloat = 0.6
    static let endScale: CGFloat = 1.9
    static let startOpacity: Float = 1.0
    static let endOpacity: Float = 0.0
    static let rightClickRings = 2
    static let rightClickRingGap: CFTimeInterval = 0.09
    /// easeOutCubic als cubic-bezier-controlepunten.
    static let easeOutCubic: [Float] = [0.33, 1, 0.68, 1]
    static let maxActivePulses = 4

    /// Startvertragingen van de pulsen per klik: links één ring, rechts twee (tweede `rightClickRingGap` later).
    static func pulseDelays(for clicks: [ClickEdgeDetector.Click]) -> [CFTimeInterval] {
        clicks.flatMap { click -> [CFTimeInterval] in
            let rings = click == .right ? rightClickRings : 1
            return (0..<rings).map { Double($0) * rightClickRingGap }
        }
    }

    private var pulses: [CALayer] = []
    var activePulseCount: Int { pulses.count }

    override init() { super.init() }
    override init(layer: Any) { super.init(layer: layer) }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    func play(at center: CGPoint, size: RingSize, color: NSColor, delay: CFTimeInterval = 0) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)

        while pulses.count >= Self.maxActivePulses { removePulse(pulses[0]) }

        let side = RingLayer.groupSide(for: size)
        let bounds = CGRect(x: 0, y: 0, width: side, height: side)
        let group = CALayer()
        group.bounds = bounds
        group.position = center
        group.contentsScale = contentsScale
        NeonRing.makeLayers(size: size, color: color, contrastRim: false, in: bounds).all.forEach {
            $0.contentsScale = contentsScale
            group.addSublayer($0)
        }
        // Model = eindwaarde: een vertraagde puls is onzichtbaar vóór de start en erna.
        group.opacity = Self.endOpacity
        group.transform = CATransform3DMakeScale(Self.endScale, Self.endScale, 1)
        addSublayer(group)
        pulses.append(group)

        let begin = group.convertTime(CACurrentMediaTime(), from: nil) + delay
        let timing = CAMediaTimingFunction(controlPoints: Self.easeOutCubic[0], Self.easeOutCubic[1],
                                           Self.easeOutCubic[2], Self.easeOutCubic[3])
        func animation(_ keyPath: String, from: Any, to: Any) -> CABasicAnimation {
            let a = CABasicAnimation(keyPath: keyPath)
            a.fromValue = from
            a.toValue = to
            a.duration = Self.duration
            a.beginTime = begin
            a.timingFunction = timing
            return a
        }
        // Vóór de eerste add, zodat alle animaties van deze transactie meetellen.
        CATransaction.setCompletionBlock { [weak self, weak group] in
            guard let self, let group else { return }
            self.removePulse(group)
        }
        group.add(animation("transform.scale", from: Self.startScale, to: Self.endScale), forKey: "pulseScale")
        group.add(animation("opacity", from: Self.startOpacity, to: Self.endOpacity), forKey: "pulseOpacity")

        CATransaction.commit()
    }

    private func removePulse(_ pulse: CALayer) {
        guard let index = pulses.firstIndex(where: { $0 === pulse }) else { return }
        pulses.remove(at: index)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        pulse.removeAllAnimations()
        pulse.removeFromSuperlayer()
        CATransaction.commit()
    }
}
