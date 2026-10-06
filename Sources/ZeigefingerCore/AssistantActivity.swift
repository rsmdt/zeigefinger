import Foundation

public struct AssistantActivity: Equatable, Sendable {
    public static let linger: TimeInterval = 3

    private var runningCalls = 0
    private var lastEnd: TimeInterval?

    public init() {}

    public mutating func begin() {
        runningCalls += 1
    }

    public mutating func end(at time: TimeInterval) {
        runningCalls = max(0, runningCalls - 1)
        lastEnd = time
    }

    public var stopsWorking: TimeInterval? {
        guard runningCalls == 0, let lastEnd else { return nil }
        return lastEnd + Self.linger
    }

    public func isWorking(at time: TimeInterval) -> Bool {
        if runningCalls > 0 { return true }
        guard let stopsWorking else { return false }
        return time < stopsWorking
    }
}
