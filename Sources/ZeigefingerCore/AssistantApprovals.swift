import Foundation

public enum AssistantDecision: Equatable, Sendable {
    case allowed
    case disabled
    case refused
    case needsApproval
}

public struct AssistantApprovals: Codable, Equatable, Sendable {
    private var isAllowedByName: [String: Bool] = [:]

    public init() {}

    public var assistants: [String] {
        isAllowedByName.keys.sorted()
    }

    public func isAllowed(_ name: String) -> Bool {
        isAllowedByName[name] == true
    }

    public func decision(for name: String, isEnabled: Bool) -> AssistantDecision {
        guard isEnabled else { return .disabled }
        switch isAllowedByName[name] {
        case true: return .allowed
        case false: return .refused
        case nil: return .needsApproval
        }
    }

    public mutating func record(_ name: String, isAllowed: Bool) {
        isAllowedByName[name] = isAllowed
    }

    public mutating func forget(_ name: String) {
        isAllowedByName[name] = nil
    }

    public static func decoded(from data: Data?) -> AssistantApprovals {
        guard let data, let approvals = try? JSONDecoder().decode(AssistantApprovals.self, from: data) else {
            return AssistantApprovals()
        }
        return approvals
    }

    public func encoded() -> Data? {
        try? JSONEncoder().encode(self)
    }
}
