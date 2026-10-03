import Testing
@testable import ZeigefingerCore

@Test func hidingDefaultsMatchOtherApps() {
    let hiding = HidingSettings()
    #expect(hiding.hidesWhenInactive)
    #expect(hiding.delay == 3)
    #expect(hiding.hidesWhenPointerHidden)
}

@Test func hidesAfterTheInactivityDelay() {
    let hiding = HidingSettings()
    #expect(!hiding.shouldHide(secondsSinceMovement: 2.9, isPointerHidden: false))
    #expect(hiding.shouldHide(secondsSinceMovement: 3, isPointerHidden: false))
}

@Test func hidesInstantlyWhenThePointerIsHidden() {
    let hiding = HidingSettings()
    #expect(hiding.shouldHide(secondsSinceMovement: 0.2, isPointerHidden: true))
}

@Test func instantHidingCanBeTurnedOff() {
    var hiding = HidingSettings()
    hiding.hidesWhenPointerHidden = false
    #expect(!hiding.shouldHide(secondsSinceMovement: 0.2, isPointerHidden: true))
    #expect(hiding.shouldHide(secondsSinceMovement: 5, isPointerHidden: true))
}

@Test func nothingHidesWhenInactiveHidingIsOff() {
    var hiding = HidingSettings()
    hiding.hidesWhenInactive = false
    #expect(!hiding.shouldHide(secondsSinceMovement: 60, isPointerHidden: true))
}

@Test func unknownPointerStateOnlyUsesTheDelay() {
    let hiding = HidingSettings()
    #expect(!hiding.shouldHide(secondsSinceMovement: 1, isPointerHidden: nil))
    #expect(hiding.shouldHide(secondsSinceMovement: 3, isPointerHidden: nil))
}

@Test func delayIsClamped() {
    var hiding = HidingSettings()
    hiding.delay = 0
    #expect(hiding.delay == 1)
    hiding.delay = 99
    #expect(hiding.delay == 10)
}
