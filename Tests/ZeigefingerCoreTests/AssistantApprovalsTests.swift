import Foundation
import Testing
@testable import ZeigefingerCore

@Test func everyAssistantIsDisabledWhileAssistantModeIsOff() {
    var approvals = AssistantApprovals()
    approvals.record("claude-code", isAllowed: true)
    #expect(approvals.decision(for: "claude-code", isEnabled: false) == .disabled)
    #expect(approvals.decision(for: "other", isEnabled: false) == .disabled)
}

@Test func anUnknownAssistantNeedsApproval() {
    #expect(AssistantApprovals().decision(for: "claude-code", isEnabled: true) == .needsApproval)
}

@Test func approvalsAndRefusalsStick() {
    var approvals = AssistantApprovals()
    approvals.record("claude-code", isAllowed: true)
    approvals.record("unknown-tool", isAllowed: false)
    #expect(approvals.decision(for: "claude-code", isEnabled: true) == .allowed)
    #expect(approvals.decision(for: "unknown-tool", isEnabled: true) == .refused)
}

@Test func forgettingAnAssistantAsksAgain() {
    var approvals = AssistantApprovals()
    approvals.record("claude-code", isAllowed: false)
    approvals.forget("claude-code")
    #expect(approvals.decision(for: "claude-code", isEnabled: true) == .needsApproval)
}

@Test func approvalsListAssistantsByName() {
    var approvals = AssistantApprovals()
    approvals.record("zed", isAllowed: false)
    approvals.record("claude-code", isAllowed: true)
    #expect(approvals.assistants == ["claude-code", "zed"])
}

@Test func approvalsRoundTripAndSurviveCorruptData() throws {
    var approvals = AssistantApprovals()
    approvals.record("claude-code", isAllowed: true)
    let data = try #require(approvals.encoded())
    #expect(AssistantApprovals.decoded(from: data) == approvals)
    #expect(AssistantApprovals.decoded(from: Data("garbage".utf8)) == AssistantApprovals())
    #expect(AssistantApprovals.decoded(from: nil) == AssistantApprovals())
}
