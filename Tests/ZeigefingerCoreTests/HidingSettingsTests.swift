import Foundation
import Testing
@testable import ZeigefingerCore

@Test func hidingDefaultsMatchOtherApps() {
    let hiding = HidingSettings()
    #expect(hiding.hidesWhenInactive)
    #expect(hiding.delay == 3)
    #expect(hiding.hidesWhenTyping)
}

@Test func hidesAfterTheInactivityDelay() {
    let hiding = HidingSettings()
    #expect(!hiding.shouldHide(secondsSinceMovement: 2.9, isTyping: false))
    #expect(hiding.shouldHide(secondsSinceMovement: 3, isTyping: false))
}

@Test func hidesInstantlyWhenTyping() {
    let hiding = HidingSettings()
    #expect(hiding.shouldHide(secondsSinceMovement: 0.2, isTyping: true))
}

@Test func instantHidingCanBeTurnedOff() {
    var hiding = HidingSettings()
    hiding.hidesWhenTyping = false
    #expect(!hiding.shouldHide(secondsSinceMovement: 0.2, isTyping: true))
    #expect(hiding.shouldHide(secondsSinceMovement: 5, isTyping: true))
}

@Test func nothingHidesWhenInactiveHidingIsOff() {
    var hiding = HidingSettings()
    hiding.hidesWhenInactive = false
    #expect(!hiding.shouldHide(secondsSinceMovement: 60, isTyping: true))
}

@Test func keyPressAfterTheLastMovementIsTyping() {
    #expect(HidingSettings.isTyping(secondsSinceKeyPress: 0.1, secondsSinceMovement: 2, secondsSinceOwnShortcut: 100))
}

@Test func keyPressBeforeTheLastMovementIsNotTyping() {
    #expect(!HidingSettings.isTyping(secondsSinceKeyPress: 2, secondsSinceMovement: 0.1, secondsSinceOwnShortcut: 100))
}

@Test func ownShortcutIsNotTyping() {
    #expect(!HidingSettings.isTyping(secondsSinceKeyPress: 0.3, secondsSinceMovement: 5, secondsSinceOwnShortcut: 0.2))
}

@Test func typingAfterOwnShortcutIsTyping() {
    #expect(HidingSettings.isTyping(secondsSinceKeyPress: 0.1, secondsSinceMovement: 5, secondsSinceOwnShortcut: 0.8))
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
