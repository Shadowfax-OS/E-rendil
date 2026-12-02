import Testing
import AppKit
import Foundation
@testable import GlowCursor

private func shape(_ l: CALayer?) -> CAShapeLayer { l as! CAShapeLayer }

@Test func configureBuildsFourSublayersInOrder() {
    let r = RingLayer()
    r.configure(size: .M, color: .red, contrastRim: true)
    let subs = r.ringGroup.sublayers ?? []
    #expect(subs.count == 4)
    #expect(subs[0] === r.glowLayer)
    #expect(subs[1] === r.tubeLayer)
    #expect(subs[2] === r.coreLayer)
    #expect(subs[3] === r.rimLayer)
}

@Test func configureWithoutRimHasThreeSublayers() {
    let r = RingLayer()
    r.configure(size: .M, color: .red, contrastRim: false)
    #expect(r.ringGroup.sublayers?.count == 3)
    #expect(r.rimLayer == nil)
}

@Test(arguments: [RingSize.S, .XL])
func lineWidthsFollowRingSize(size: RingSize) {
    let r = RingLayer()
    r.configure(size: size, color: .red, contrastRim: true)
    #expect(r.tubeLayer.lineWidth == size.lineWidth)
    #expect(r.glowLayer.lineWidth == 2 * size.lineWidth)
    #expect(r.coreLayer.lineWidth == 0.35 * size.lineWidth)
    #expect(r.glowLayer.shadowRadius == size.glowRadius)
    #expect(r.glowLayer.opacity == 0.7)
    let side = RingLayer.groupSide(for: size)
    #expect(r.ringGroup.bounds.size == CGSize(width: side, height: side))
}

@Test func moveHidesAndPositionsWithoutTouchingPaths() {
    let r = RingLayer()
    r.configure(size: .M, color: .red, contrastRim: true)
    let before = [r.glowLayer, r.tubeLayer, r.coreLayer, r.rimLayer!].map { $0.path }
    r.move(to: nil)
    #expect(r.ringGroup.isHidden)
    r.move(to: CGPoint(x: 120, y: 340))
    #expect(!r.ringGroup.isHidden)
    #expect(r.ringGroup.position == CGPoint(x: 120, y: 340))
    let after = [r.glowLayer, r.tubeLayer, r.coreLayer, r.rimLayer!].map { $0.path }
    #expect(before == after)
}

@Test func glowShadowPathIsOutlineNotDisc() {
    let r = RingLayer()
    r.configure(size: .M, color: .red, contrastRim: true)
    let b = r.ringGroup.bounds
    let center = CGPoint(x: b.midX, y: b.midY)
    let onRing = CGPoint(x: b.midX + RingSize.M.diameter / 2, y: b.midY)
    let sp = r.glowLayer.shadowPath!
    #expect(sp.contains(center) == false)
    #expect(sp.contains(onRing) == true)
}

@Test func configureOnlyRebuildsOnChange() {
    let r = RingLayer()
    r.configure(size: .M, color: .red, contrastRim: true)
    let tube = r.tubeLayer
    let path = tube.path
    r.configure(size: .M, color: .red, contrastRim: true)
    #expect(r.tubeLayer === tube)
    #expect(r.tubeLayer.path == path)
    r.configure(size: .L, color: .red, contrastRim: true)
    #expect(r.tubeLayer.lineWidth == RingSize.L.lineWidth)
    r.configure(size: .L, color: .red, contrastRim: false)
    #expect(r.rimLayer == nil)
}

@Test func configureWithEqualPaletteColorDoesNotRebuild() {
    let r = RingLayer()
    r.configure(size: .M, color: NeonPalette.color(named: "Lime"), contrastRim: true)
    let tube = r.tubeLayer
    let group = r.ringGroup.sublayers
    // Nieuwe NSColor-instantie met dezelfde naam: gelijke waarde, geen herbouw.
    r.configure(size: .M, color: NeonPalette.color(named: "Lime"), contrastRim: true)
    #expect(r.tubeLayer === tube)
    #expect(r.ringGroup.sublayers == group)
    r.configure(size: .M, color: NeonPalette.color(named: "Neon Roze"), contrastRim: true)
    #expect(r.tubeLayer !== tube)
}

@Test func contrastRimPersistsAndDefaultsTrue() {
    let d = UserDefaults(suiteName: "GlowCursorTests.\(UUID().uuidString)")!
    let s1 = EffectsState(defaults: d)
    #expect(s1.contrastRimEnabled == true)
    s1.contrastRimEnabled = false
    #expect(EffectsState(defaults: d).contrastRimEnabled == false)
}

@Test func groupMarginFitsGaussianGlow() {
    let r = RingLayer()
    r.configure(size: .XL, color: .red, contrastRim: true)
    #expect(r.ringGroup.bounds.width == RingLayer.groupSide(for: .XL))
    let box = r.glowLayer.shadowPath!.boundingBoxOfPath
        .insetBy(dx: -3 * RingSize.XL.glowRadius, dy: -3 * RingSize.XL.glowRadius)
    #expect(r.ringGroup.bounds.contains(box))
}
