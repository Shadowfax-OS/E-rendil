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

@Test @MainActor func pulseDelayShiftsBeginTime() throws {
    let layer = PulseLayer()
    layer.frame = CGRect(x: 0, y: 0, width: 800, height: 600)
    layer.play(at: .zero, size: .M, color: .systemGreen, delay: 0)
    layer.play(at: .zero, size: .M, color: .systemGreen, delay: 0.09)
    let subs = try #require(layer.sublayers)
    #expect(subs.count == 2)
    func begin(_ l: CALayer) throws -> CFTimeInterval {
        try #require(l.animation(forKey: "pulseOpacity") as? CABasicAnimation).beginTime
    }
    let diff = try begin(subs[1]) - begin(subs[0])
    #expect(abs(diff - 0.09) < 0.02)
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

@Test @MainActor func pulseUsesEaseOutCubicTimingFunction() throws {
    let layer = PulseLayer()
    layer.play(at: .zero, size: .M, color: .systemGreen)
    let pulse = try #require(layer.sublayers?.first)
    for key in ["pulseScale", "pulseOpacity"] {
        let anim = try #require(pulse.animation(forKey: key) as? CABasicAnimation)
        let tf = try #require(anim.timingFunction)
        var p1: [Float] = [0, 0], p2: [Float] = [0, 0]
        tf.getControlPoint(at: 1, values: &p1)
        tf.getControlPoint(at: 2, values: &p2)
        #expect(p1 == [0.33, 1])
        #expect(p2 == [0.68, 1])
    }
}

@Test func pulseDelaysPerClick() {
    #expect(PulseLayer.pulseDelays(for: []) == [])
    #expect(PulseLayer.pulseDelays(for: [.left]) == [0])
    #expect(PulseLayer.pulseDelays(for: [.right]) == [0, PulseLayer.rightClickRingGap])
    #expect(PulseLayer.pulseDelays(for: [.left, .right]) == [0, 0, PulseLayer.rightClickRingGap])
}
