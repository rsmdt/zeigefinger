import Testing
@testable import ZeigefingerCore

private func isClose(_ a: DemoPoint, _ b: DemoPoint, tolerance: Double = 0.02) -> Bool {
    abs(a.x - b.x) <= tolerance && abs(a.y - b.y) <= tolerance
}

private let samplePhases = stride(from: 0.0, to: 1.0, by: 0.001).map { $0 }

@Test func demoPhaseLoopsOverThePeriod() {
    #expect(OnboardingDemo.phase(at: 0) == 0)
    #expect(abs(OnboardingDemo.phase(at: OnboardingDemo.period * 2.25) - 0.25) < 1e-9)
    #expect(abs(OnboardingDemo.phase(at: -OnboardingDemo.period * 0.25) - 0.75) < 1e-9)
}

@Test func demoPointerStaysInsideTheScreenAndLoopsSeamlessly() {
    for phase in samplePhases {
        let point = OnboardingDemo.pointer(atPhase: phase)
        #expect((0.1...0.9).contains(point.x) && (0.1...0.9).contains(point.y))
    }
    #expect(isClose(OnboardingDemo.pointer(atPhase: 0), OnboardingDemo.pointer(atPhase: 0.999)))
}

@Test func demoRippleStartsAtTheClickAndFadesOut() {
    let click = OnboardingDemo.clickPhases[0]
    let ripples = OnboardingDemo.ripples(atPhase: click)
    #expect(ripples.count == 1)
    #expect(ripples.first?.progress == 0)
    #expect(ripples.first?.position == OnboardingDemo.pointer(atPhase: click))
    #expect(OnboardingDemo.ripples(atPhase: click + OnboardingDemo.rippleDuration + 0.01).isEmpty)
}

@Test func demoRipplesAlternateLeftAndRightClicks() {
    let kinds = OnboardingDemo.clickPhases.map { OnboardingDemo.ripples(atPhase: $0).first?.isRightClick }
    #expect(kinds == [false, true, false, true])
}

@Test func demoRippleContinuesAcrossTheLoop() {
    let lastClick = OnboardingDemo.clickPhases.last!
    let wrapped = (lastClick + OnboardingDemo.rippleDuration / 2).truncatingRemainder(dividingBy: 1)
    #expect(OnboardingDemo.ripples(atPhase: wrapped).contains { abs($0.progress - 0.5) < 1e-9 })
}

@Test func demoWebcamBubbleMovesWithoutJumps() {
    var previous = OnboardingDemo.webcam(atPhase: 0)
    for phase in samplePhases.dropFirst() + [0.0] {
        let frame = OnboardingDemo.webcam(atPhase: phase)
        #expect(isClose(frame.bubble, previous.bubble) && isClose(frame.pointer, previous.pointer))
        previous = frame
    }
}

@Test func demoWebcamBubbleSnapsToBothCorners() {
    #expect(isClose(OnboardingDemo.webcam(atPhase: 0.4999).bubble, OnboardingDemo.leftCorner, tolerance: 1e-3))
    #expect(isClose(OnboardingDemo.webcam(atPhase: 0.9999).bubble, OnboardingDemo.rightCorner, tolerance: 1e-3))
}

@Test func demoWebcamPointerCarriesTheBubbleWhileDragging() {
    let frame = OnboardingDemo.webcam(atPhase: 0.25)
    #expect(frame.pointer == frame.bubble)
    #expect(frame.bubble != OnboardingDemo.rightCorner && frame.bubble != OnboardingDemo.leftCorner)
}
