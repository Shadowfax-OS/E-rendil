import Testing
import AppKit
@testable import GlowCursor

@Test @MainActor func pulsePlayAddsOnePulseWithBothAnimations() throws {
    let layer = PulseLayer()
    layer.frame = CGRect(x: 0, y: 0, width: 800, height: 600)
    layer.play(at: CGPoint(x: 100, y: 100), size: .M, color: .systemOrange)
    #expect(layer.activePulseCount == 1)

    let pulse = try #require(layer.sublayers?.first)
    #expect(pulse.shouldRasterize == false)
    #expect(pulse.bounds.width == RingLayer.groupSide(for: .M))
    #expect(pulse.position == CGPoint(x: 100, y: 100))
    #expect(pulse.opacity == 0) // model = eindwaarde

    let scale = try #require(pulse.animation(forKey: "pulseScale") as? CABasicAnimation)
    #expect(scale.keyPath == "transform.scale")
    #expect(scale.duration == 0.38)
    #expect((scale.fromValue as? NSNumber)?.doubleValue == 0.6)
    #expect((scale.toValue as? NSNumber)?.doubleValue == 1.9)
    let fade = try #require(pulse.animation(forKey: "pulseOpacity") as? CABasicAnimation)
    #expect(fade.keyPath == "opacity")
    #expect(fade.duration == 0.38)
    #expect((fade.fromValue as? NSNumber)?.doubleValue == 1.0)
    #expect((fade.toValue as? NSNumber)?.doubleValue == 0.0)
}

@Test @MainActor func pulsePoolCapsAtFour() {
    let layer = PulseLayer()
    for i in 0..<5 {
        layer.play(at: CGPoint(x: Double(i), y: 0), size: .S, color: .systemBlue)
    }
    #expect(layer.activePulseCount == 4)
    // oudste (x == 0) is weg
    #expect(layer.sublayers?.contains { $0.position.x == 0 } == false)
}

@Test @MainActor func pulseDelayedStaysInvisibleBeforeStart() throws {
    let layer = PulseLayer()
    layer.frame = CGRect(x: 0, y: 0, width: 800, height: 600)
    layer.play(at: .zero, size: .M, color: .systemGreen, delay: 0.09)
    let pulse = try #require(layer.sublayers?.first)
    #expect(pulse.opacity == 0)
    let fade = try #require(pulse.animation(forKey: "pulseOpacity") as? CABasicAnimation)
    #expect(fade.beginTime > 0)
}
