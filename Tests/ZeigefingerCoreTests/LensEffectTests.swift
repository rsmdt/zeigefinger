import Testing
@testable import ZeigefingerCore

@Test func loupeMagnifiesFlat() {
    #expect(LensEffect.loupe.bulge == 0)
}

@Test func fisheyeBulgesGently() {
    #expect(LensEffect.fisheye.bulge == 0.35)
}

@Test func bulgeStaysInUnitRange() {
    for effect in LensEffect.allCases {
        #expect((0...1).contains(effect.bulge))
    }
}
