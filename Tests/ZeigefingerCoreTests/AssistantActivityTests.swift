import Testing
@testable import ZeigefingerCore

@Test func idleAssistantIsNotWorking() {
    #expect(!AssistantActivity().isWorking(at: 100))
}

@Test func workingWhileACallRuns() {
    var activity = AssistantActivity()
    activity.begin()
    #expect(activity.isWorking(at: 100))
    #expect(activity.isWorking(at: 10_000))
}

@Test func keepsWorkingBrieflyAfterTheLastCall() {
    var activity = AssistantActivity()
    activity.begin()
    activity.end(at: 100)
    #expect(activity.isWorking(at: 100 + AssistantActivity.linger - 0.1))
    #expect(!activity.isWorking(at: 100 + AssistantActivity.linger))
    #expect(activity.stopsWorking == 100 + AssistantActivity.linger)
}

@Test func overlappingCallsKeepWorkingUntilTheLastEnds() {
    var activity = AssistantActivity()
    activity.begin()
    activity.begin()
    activity.end(at: 100)
    #expect(activity.isWorking(at: 200))
    #expect(activity.stopsWorking == nil)
    activity.end(at: 300)
    #expect(!activity.isWorking(at: 300 + AssistantActivity.linger))
}

@Test func extraEndsDoNotGoNegative() {
    var activity = AssistantActivity()
    activity.end(at: 100)
    activity.begin()
    #expect(activity.isWorking(at: 1_000))
}
