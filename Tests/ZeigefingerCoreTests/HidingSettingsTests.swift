import Foundation
import Testing
@testable import ZeigefingerCore

@Test func hidingDefaultsMatchOtherApps() {
    let hiding = HidingSettings()
    #expect(hiding.hidesWhenInactive)
    #expect(hiding.delay == 3)
    #expect(hiding.hidesWhenTyping)
}

private let longAgo = 100.0

@Test func hidesAfterTheInactivityDelay() {
    let hiding = HidingSettings()
    #expect(
        !hiding.shouldHide(secondsSinceMovement: 2.9, secondsSinceKeyPress: longAgo, secondsSinceOwnShortcut: longAgo))
    #expect(hiding.shouldHide(secondsSinceMovement: 3, secondsSinceKeyPress: longAgo, secondsSinceOwnShortcut: longAgo))
}

@Test func keyPressAfterTheLastMovementHidesInstantly() {
    let hiding = HidingSettings()
    #expect(hiding.shouldHide(secondsSinceMovement: 2, secondsSinceKeyPress: 0.1, secondsSinceOwnShortcut: longAgo))
}

@Test func keyPressBeforeTheLastMovementDoesNotHide() {
    let hiding = HidingSettings()
    #expect(!hiding.shouldHide(secondsSinceMovement: 0.1, secondsSinceKeyPress: 2, secondsSinceOwnShortcut: longAgo))
}

@Test func simultaneousKeyAndMoveIsNotTyping() {
    let hiding = HidingSettings()
    #expect(!hiding.shouldHide(secondsSinceMovement: 0.5, secondsSinceKeyPress: 0.5, secondsSinceOwnShortcut: longAgo))
}

@Test func ownShortcutDoesNotHideInstantly() {
    let hiding = HidingSettings()
    #expect(!hiding.shouldHide(secondsSinceMovement: 2, secondsSinceKeyPress: 0.3, secondsSinceOwnShortcut: 0.2))
}

@Test func typingAfterOwnShortcutHidesInstantly() {
    let hiding = HidingSettings()
    #expect(hiding.shouldHide(secondsSinceMovement: 2, secondsSinceKeyPress: 0.1, secondsSinceOwnShortcut: 0.8))
}

@Test func instantHidingCanBeTurnedOff() {
    var hiding = HidingSettings()
    hiding.hidesWhenTyping = false
    #expect(!hiding.shouldHide(secondsSinceMovement: 0.2, secondsSinceKeyPress: 0.1, secondsSinceOwnShortcut: longAgo))
    #expect(hiding.shouldHide(secondsSinceMovement: 5, secondsSinceKeyPress: 0.1, secondsSinceOwnShortcut: longAgo))
}

@Test func typingWithInactiveOffNeverHides() {
    var hiding = HidingSettings()
    hiding.hidesWhenInactive = false
    #expect(!hiding.shouldHide(secondsSinceMovement: 60, secondsSinceKeyPress: 0.1, secondsSinceOwnShortcut: longAgo))
    #expect(!hiding.effectiveHidesWhenTyping)
    #expect(hiding.hidesWhenTyping)
}

@Test func delayIsClamped() {
    var hiding = HidingSettings()
    hiding.delay = 0
    #expect(hiding.delay == 1)
    hiding.delay = 99
    #expect(hiding.delay == 10)
}

@Test func savedHidingSettingsSurviveTheRename() {
    let json = #"{"hiding":{"hidesWhenInactive":false,"delay":6,"hidesWhenPointerHidden":false}}"#
    let hiding = AppSettings.decoded(from: Data(json.utf8)).hiding
    #expect(!hiding.hidesWhenInactive)
    #expect(hiding.delay == 6)
    #expect(hiding.hidesWhenTyping)
}

@Test func decodedDelayIsClamped() {
    #expect(decodeSettings(#"{"hiding":{"delay":60}}"#).hiding.delay == HidingSettings.delayRange.upperBound)
}
