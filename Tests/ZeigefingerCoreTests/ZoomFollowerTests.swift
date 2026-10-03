import CoreGraphics
import Testing
@testable import ZeigefingerCore

private let screen = CGSize(width: 1600, height: 1000)

@Test func firstStepSnapsToGoal() {
    var follower = ZoomFollower()
    let step = follower.step(goal: CGPoint(x: 800, y: 500), display: 0, screenSize: screen, level: 2)
    #expect(step.contentsRect == CGRect(x: 0.25, y: 0.25, width: 0.5, height: 0.5))
    #expect(!step.isSettling)
}

@Test func followsSmoothlyAndSettles() {
    var follower = ZoomFollower()
    _ = follower.step(goal: CGPoint(x: 0, y: 0), display: 0, screenSize: screen, level: 2)
    let first = follower.step(goal: CGPoint(x: 1600, y: 1000), display: 0, screenSize: screen, level: 2)
    #expect(first.isSettling)
    #expect(first.contentsRect.minX > 0 && first.contentsRect.minX < 0.5)
    var steps = 1
    var isSettling = first.isSettling
    while isSettling && steps < 100 {
        isSettling = follower.step(goal: CGPoint(x: 1600, y: 1000), display: 0, screenSize: screen, level: 2).isSettling
        steps += 1
    }
    #expect(!isSettling)
    #expect(steps < 60)
}

@Test func returningToDisplayResumesFromItsLastFocus() {
    var follower = ZoomFollower()
    _ = follower.step(goal: CGPoint(x: 100, y: 100), display: 0, screenSize: screen, level: 2)
    _ = follower.step(goal: CGPoint(x: 900, y: 900), display: 1, screenSize: screen, level: 2)
    let back = follower.step(goal: CGPoint(x: 1500, y: 100), display: 0, screenSize: screen, level: 2)
    #expect(back.isSettling)
}

@Test func resetForgetsEveryDisplay() {
    var follower = ZoomFollower()
    _ = follower.step(goal: CGPoint(x: 100, y: 100), display: 0, screenSize: screen, level: 2)
    follower.reset()
    #expect(!follower.step(goal: CGPoint(x: 1500, y: 900), display: 0, screenSize: screen, level: 2).isSettling)
}
