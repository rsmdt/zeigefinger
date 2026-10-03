import Testing
@testable import ZeigefingerCore

@Test func loupeMagnifiesFlat() {
    #expect(LensEffect.loupe.bulge == 0)
}

@Test func fisheyeBulgesMoreThanTheMagnifyingGlass() {
    #expect(LensEffect.magnifyingGlass.bulge > 0)
    #expect(LensEffect.fisheye.bulge > LensEffect.magnifyingGlass.bulge)
}

@Test func bulgeStaysInUnitRange() {
    for effect in LensEffect.allCases {
        #expect((0...1).contains(effect.bulge))
    }
}
