import Testing
@testable import ZeigefingerCore

@Test func plainLensIsFlatAndUnadorned() {
    let optics = LensEffect.plain.optics
    #expect(optics.bulge == 0)
    #expect(optics.vignette == 0)
    #expect(optics.highlight == 0)
    #expect(optics.chromaticFringe == 0)
    #expect(optics.rim == .glass)
    #expect(!optics.castsShadow)
}

@Test func realisticLensesHaveARimAndShadow() {
    for effect in [LensEffect.magnifyingGlass, .fisheye, .loupe] {
        #expect(effect.optics.rim != .glass)
        #expect(effect.optics.rimWidth > 0)
        #expect(effect.optics.castsShadow)
    }
}

@Test func fisheyeBulgesMoreThanTheMagnifyingGlass() {
    #expect(LensEffect.fisheye.optics.bulge > LensEffect.magnifyingGlass.optics.bulge)
    #expect(LensEffect.magnifyingGlass.optics.bulge > 0)
}

@Test func loupeHasColorFringingAndTheThickestRim() {
    let loupe = LensEffect.loupe.optics
    #expect(loupe.chromaticFringe > 0)
    #expect(loupe.bulge == 0)
    #expect(loupe.rim == .barrel)
    for effect in LensEffect.allCases where effect != .loupe {
        #expect(loupe.rimWidth > effect.optics.rimWidth)
        #expect(effect.optics.chromaticFringe == 0)
    }
}

@Test func opticalStrengthsStayInUnitRange() {
    for effect in LensEffect.allCases {
        let optics = effect.optics
        #expect((0...1).contains(optics.bulge))
        #expect((0...1).contains(optics.vignette))
        #expect((0...1).contains(optics.highlight))
        #expect((0...0.05).contains(optics.chromaticFringe))
    }
}
