import Testing
import AppKit
import Carbon.HIToolbox
@testable import GlowCursor

private let size = CGSize(width: 200, height: 100)
private let pinned = CGRect(x: 50, y: 60, width: 300, height: 200)

// MARK: spotlightHole

@Test func holeIsNilWhenDisabled() {
    #expect(OverlayController.spotlightHole(screenID: 1, cursorLocal: CGPoint(x: 500, y: 300), enabled: false,
                                            mode: .follow, size: size, pinnedRect: nil, pinnedScreenID: nil) == nil)
    #expect(OverlayController.spotlightHole(screenID: 1, cursorLocal: nil, enabled: false,
                                            mode: .pinned, size: size, pinnedRect: pinned, pinnedScreenID: 1) == nil)
}

@Test func followHoleCentersOnCursorOnlyOnCursorScreen() {
    let on = OverlayController.spotlightHole(screenID: 1, cursorLocal: CGPoint(x: 500, y: 300), enabled: true,
                                             mode: .follow, size: size, pinnedRect: nil, pinnedScreenID: nil)
    #expect(on == CGRect(x: 400, y: 250, width: 200, height: 100))
    let off = OverlayController.spotlightHole(screenID: 2, cursorLocal: nil, enabled: true,
                                              mode: .follow, size: size, pinnedRect: nil, pinnedScreenID: nil)
    #expect(off == nil)
}

@Test func pinnedHoleOnlyOnPinnedScreenRegardlessOfCursor() {
    let on = OverlayController.spotlightHole(screenID: 2, cursorLocal: nil, enabled: true,
                                             mode: .pinned, size: size, pinnedRect: pinned, pinnedScreenID: 2)
    #expect(on == pinned)
    let cursorElsewhere = OverlayController.spotlightHole(screenID: 1, cursorLocal: CGPoint(x: 5, y: 5), enabled: true,
                                                          mode: .pinned, size: size, pinnedRect: pinned, pinnedScreenID: 2)
    #expect(cursorElsewhere == nil)
}

@Test func pinnedWithoutRectBehavesAsFollow() {
    let h = OverlayController.spotlightHole(screenID: 1, cursorLocal: CGPoint(x: 500, y: 300), enabled: true,
                                            mode: .pinned, size: size, pinnedRect: nil, pinnedScreenID: nil)
    #expect(h == CGRect(x: 400, y: 250, width: 200, height: 100))
}

// MARK: visibility

@Test func visibilityFollowsStyleAndBorder() {
    let off = OverlayController.spotlightVisibility(enabled: false, style: .dim, border: true)
    #expect(off.dim == false && off.frosted == false && off.border == false)
    let dim = OverlayController.spotlightVisibility(enabled: true, style: .dim, border: true)
    #expect(dim.dim == true && dim.frosted == false && dim.border == true)
    let frosted = OverlayController.spotlightVisibility(enabled: true, style: .frosted, border: false)
    #expect(frosted.dim == false && frosted.frosted == true && frosted.border == false)
}

// MARK: resize

@Test func resizeActionsStepAndClamp() {
    let screen = CGSize(width: 1000, height: 600)
    let s = CGSize(width: 500, height: 300)
    #expect(EffectsState.spotlightSize(after: .spotlightWider, size: s, screen: screen) == CGSize(width: 540, height: 300))
    #expect(EffectsState.spotlightSize(after: .spotlightNarrower, size: s, screen: screen) == CGSize(width: 460, height: 300))
    #expect(EffectsState.spotlightSize(after: .spotlightTaller, size: s, screen: screen) == CGSize(width: 500, height: 340))
    #expect(EffectsState.spotlightSize(after: .spotlightShorter, size: s, screen: screen) == CGSize(width: 500, height: 260))
    #expect(EffectsState.spotlightSize(after: .toggleRing, size: s, screen: screen) == s)
    // clamp
    #expect(EffectsState.spotlightSize(after: .spotlightNarrower, size: SpotlightGeometry.minSize, screen: screen) == SpotlightGeometry.minSize)
    #expect(EffectsState.spotlightSize(after: .spotlightWider, size: screen, screen: screen) == screen)
}

// MARK: hotkeys

@Test func resizeHotKeysBindArrowsWithShift() {
    func b(_ a: HotKeyAction) -> (keyCode: UInt32, modifiers: UInt32)? {
        HotKeyManager.defaultBindings.first { $0.action == a }.map { ($0.keyCode, $0.modifiers) }
    }
    let mods = UInt32(controlKey | optionKey | shiftKey)
    #expect(b(.spotlightNarrower)?.keyCode == UInt32(kVK_LeftArrow))
    #expect(b(.spotlightWider)?.keyCode == UInt32(kVK_RightArrow))
    #expect(b(.spotlightShorter)?.keyCode == UInt32(kVK_DownArrow))
    #expect(b(.spotlightTaller)?.keyCode == UInt32(kVK_UpArrow))
    for a in [HotKeyAction.spotlightNarrower, .spotlightWider, .spotlightShorter, .spotlightTaller] {
        #expect(b(a)?.modifiers == mods)
    }
    #expect(HotKeyAction.allCases.last == .resetAll)
}

// MARK: SpotlightLayer

private func contains(_ path: CGPath?, _ p: CGPoint) -> Bool {
    path?.contains(p, using: .evenOdd) ?? false
}

@Test @MainActor func spotlightLayerHoleExcludesInsideAndIncludesOutside() {
    let layer = SpotlightLayer()
    layer.frame = CGRect(x: 0, y: 0, width: 1000, height: 600)
    layer.update(hole: CGRect(x: 400, y: 250, width: 200, height: 100))
    let path = (layer.mask as? CAShapeLayer)?.path
    #expect(contains(path, CGPoint(x: 500, y: 300)) == false)
    #expect(contains(path, CGPoint(x: 100, y: 100)) == true)
}

@Test @MainActor func spotlightLayerNilHoleDimsEverything() {
    let layer = SpotlightLayer()
    layer.frame = CGRect(x: 0, y: 0, width: 1000, height: 600)
    layer.update(hole: nil)
    let path = (layer.mask as? CAShapeLayer)?.path
    #expect(contains(path, CGPoint(x: 500, y: 300)) == true)
}

// MARK: SpotlightBorderLayer

@Test @MainActor func borderLayerStrokeMatchesTokens() {
    let layer = SpotlightBorderLayer()
    layer.frame = CGRect(x: 0, y: 0, width: 1000, height: 600)
    let color = NSColor(srgbRed: 1, green: 0.5, blue: 0, alpha: 1)
    layer.update(hole: CGRect(x: 400, y: 250, width: 200, height: 100), color: color)
    let shape = layer.shapeLayer
    #expect(shape.isHidden == false)
    #expect(shape.fillColor == nil)
    #expect(shape.lineWidth == SpotlightGeometry.borderWidth)
    #expect(shape.strokeColor != nil)
    #expect(NSColor(cgColor: shape.strokeColor!)?.alphaComponent.isApproximately(SpotlightGeometry.borderOpacity) == true)
    // De lijn ligt volledig buiten het gat: het pad is het gat, een halve lijnbreedte uitgezet.
    let half = SpotlightGeometry.borderWidth / 2
    #expect(shape.path?.boundingBoxOfPath == CGRect(x: 400 - half, y: 250 - half, width: 200 + 2 * half, height: 100 + 2 * half))
}

@Test @MainActor func borderStrokeStaysOutsideTheHole() throws {
    let layer = SpotlightBorderLayer()
    layer.frame = CGRect(x: 0, y: 0, width: 1000, height: 600)
    let hole = CGRect(x: 400, y: 250, width: 200, height: 100)
    layer.update(hole: hole, color: .orange)
    let path = try #require(layer.shapeLayer.path)
    let stroked = path.copy(strokingWithWidth: layer.shapeLayer.lineWidth, lineCap: .butt, lineJoin: .miter, miterLimit: 10)
    // Net binnen het gat (0,5 pt): geen rand. Net erbuiten: wel rand.
    #expect(!stroked.contains(CGPoint(x: hole.minX + 0.5, y: hole.midY)))
    #expect(!stroked.contains(CGPoint(x: hole.maxX - 0.5, y: hole.midY)))
    #expect(!stroked.contains(CGPoint(x: hole.midX, y: hole.minY + 0.5)))
    #expect(!stroked.contains(CGPoint(x: hole.midX, y: hole.maxY - 0.5)))
    #expect(stroked.contains(CGPoint(x: hole.minX - 0.5, y: hole.midY)))
    #expect(stroked.contains(CGPoint(x: hole.maxX + 0.5, y: hole.midY)))
}

@Test @MainActor func borderLayerNilHoleHides() {
    let layer = SpotlightBorderLayer()
    layer.update(hole: CGRect(x: 0, y: 0, width: 200, height: 100), color: .orange)
    layer.update(hole: nil, color: .orange)
    #expect(layer.shapeLayer.isHidden == true)
}

private extension CGFloat {
    func isApproximately(_ o: CGFloat) -> Bool { abs(self - o) < 0.01 }
}

// MARK: FrostedSpotlightView

@Test @MainActor func frostedViewNeverTakesMouseEvents() {
    let v = FrostedSpotlightView(frame: NSRect(x: 0, y: 0, width: 1000, height: 600))
    #expect(v.hitTest(NSPoint(x: 500, y: 300)) == nil)
}

@Test @MainActor func frostedViewConfiguration() {
    let v = FrostedSpotlightView(frame: NSRect(x: 0, y: 0, width: 1000, height: 600))
    #expect(v.subviews.count == 2)
    #expect(v.subviews.first === v.effectView)
    #expect(v.subviews.last === v.dimView)
    #expect(v.effectView.blendingMode == .behindWindow)
    #expect(v.effectView.material == .hudWindow)
    #expect(v.effectView.state == .active)
    #expect(v.effectView.frame == v.bounds && v.dimView.frame == v.bounds)
    let opacity = CGFloat(v.dimView.layer?.opacity ?? 0)
    #expect(abs(opacity - SpotlightGeometry.frostedDim) < 0.01)
}

@Test @MainActor func frostedViewMasksBothViewsWithFollowHole() {
    let v = FrostedSpotlightView(frame: NSRect(x: 0, y: 0, width: 1000, height: 600))
    v.update(hole: CGRect(x: 400, y: 250, width: 200, height: 100))
    let masks = [v.effectView.layer?.mask as? CAShapeLayer, v.dimView.layer?.mask as? CAShapeLayer]
    #expect(masks.allSatisfy { $0 != nil && $0!.fillRule == .evenOdd })
    for mask in masks {
        #expect(contains(mask?.path, CGPoint(x: 500, y: 300)) == false)
        #expect(contains(mask?.path, CGPoint(x: 100, y: 100)) == true)
    }
    v.update(hole: nil)
    for mask in [v.effectView.layer?.mask as? CAShapeLayer, v.dimView.layer?.mask as? CAShapeLayer] {
        #expect(contains(mask?.path, CGPoint(x: 500, y: 300)) == true)
    }
}
