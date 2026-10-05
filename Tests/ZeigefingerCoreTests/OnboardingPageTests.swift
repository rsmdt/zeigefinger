import Testing
@testable import ZeigefingerCore

@Test func onboardingStartsWithWelcomeAndEndsWithPermissions() {
    #expect(OnboardingPage.allCases.first == .welcome)
    #expect(OnboardingPage.allCases.last == .permissions)
}

@Test func onboardingWalksThroughEveryPageInOrder() {
    var visited = [OnboardingPage.welcome]
    while let next = visited.last?.next {
        visited.append(next)
    }
    #expect(visited == OnboardingPage.allCases)
}

@Test func onboardingWalksBackToWelcome() {
    var visited = [OnboardingPage.permissions]
    while let previous = visited.last?.previous {
        visited.append(previous)
    }
    #expect(visited == OnboardingPage.allCases.reversed())
}

@Test func onboardingHasNoPageBeforeWelcomeOrAfterPermissions() {
    #expect(OnboardingPage.welcome.previous == nil)
    #expect(OnboardingPage.permissions.next == nil)
}
