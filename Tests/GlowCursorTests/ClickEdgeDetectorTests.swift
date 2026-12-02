import Testing
@testable import GlowCursor

@Test func detectorFirstFeedOnlySeeds() {
    var d = ClickEdgeDetector()
    #expect(d.feed(pressedButtons: 1) == []) // knop al ingedrukt bij start: geen spookklik
    #expect(d.feed(pressedButtons: 1) == [])
}

@Test func detectorHoldingProducesNoClick() {
    var d = ClickEdgeDetector()
    _ = d.feed(pressedButtons: 0)
    #expect(d.feed(pressedButtons: 1) == [.left])
    #expect(d.feed(pressedButtons: 1) == [])
    #expect(d.feed(pressedButtons: 1) == [])
}

@Test func detectorLeftAndRight() {
    var d = ClickEdgeDetector()
    _ = d.feed(pressedButtons: 0)
    #expect(d.feed(pressedButtons: 1) == [.left])
    #expect(d.feed(pressedButtons: 0) == [])
    #expect(d.feed(pressedButtons: 2) == [.right])
}

@Test func detectorBothAtOnce() {
    var d = ClickEdgeDetector()
    _ = d.feed(pressedButtons: 0)
    #expect(d.feed(pressedButtons: 3) == [.left, .right])
}

@Test func detectorSecondButtonWhileHoldingFirst() {
    var d = ClickEdgeDetector()
    _ = d.feed(pressedButtons: 0)
    _ = d.feed(pressedButtons: 1)
    #expect(d.feed(pressedButtons: 3) == [.right])
}

@Test func detectorPressReleasePressIsTwoClicks() {
    var d = ClickEdgeDetector()
    _ = d.feed(pressedButtons: 0)
    var clicks = 0
    for p in [1, 0, 1] { clicks += d.feed(pressedButtons: p).count }
    #expect(clicks == 2)
}

@Test func detectorResetReseeds() {
    var d = ClickEdgeDetector()
    _ = d.feed(pressedButtons: 0)
    d.reset()
    #expect(d.feed(pressedButtons: 1) == [])
    #expect(d.feed(pressedButtons: 0) == [])
    #expect(d.feed(pressedButtons: 1) == [.left])
}

@Test func shouldPlayPulseTruthTable() {
    #expect(OverlayController.shouldPlayPulse(clickPulseEnabled: true, drawModeEnabled: false))
    #expect(!OverlayController.shouldPlayPulse(clickPulseEnabled: true, drawModeEnabled: true))
    #expect(!OverlayController.shouldPlayPulse(clickPulseEnabled: false, drawModeEnabled: false))
    #expect(!OverlayController.shouldPlayPulse(clickPulseEnabled: false, drawModeEnabled: true))
}
