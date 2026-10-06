import Foundation
import Testing
@testable import ZeigefingerCore

@Test func defaultsMatchAgreedValues() {
    let settings = AppSettings()
    #expect(!settings.highlightEnabled)
    #expect(!settings.rippleEnabled)
    #expect(!settings.spotlightEnabled)
    #expect(!settings.zoomEnabled)
    #expect(!settings.webcamEnabled)
    #expect(!settings.assistantEnabled)
    #expect(settings.ripple.size == 64)
    #expect(settings.webcam.size == 200)
    #expect(settings.webcam.placement == .defaultPlacement)
}

@Test func everyFieldRoundTripsThroughJSON() throws {
    let settings = customizedSettings()
    let data = try #require(settings.encoded())
    #expect(AppSettings.decoded(from: data) == settings)
}

@Test func fallsBackToDefaultsForMissingOrCorruptData() {
    #expect(AppSettings.decoded(from: nil) == AppSettings())
    #expect(AppSettings.decoded(from: Data("garbage".utf8)) == AppSettings())
    #expect(AppSettings.decoded(from: Data("{}".utf8)) == AppSettings())
}

@Test func oneBrokenGroupDoesNotWipeTheOthers() {
    let json = #"{"highlightEnabled":false,"zoom":{"level":"oops"}}"#
    let settings = AppSettings.decoded(from: Data(json.utf8))
    #expect(!settings.highlightEnabled)
    #expect(settings.zoom == ZoomSettings())
}
