public struct HidingSettings: Codable, Equatable, Sendable {
    public static let delayRange: ClosedRange<Double> = 1...10

    public var hidesWhenInactive = true
    public var delay: Double = 3 {
        didSet { delay = delay.clamped(to: Self.delayRange) }
    }
    public var hidesWhenTyping = true

    public init() {}

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        var decoded = HidingSettings()
        decoded.hidesWhenInactive = container.value(.hidesWhenInactive, default: decoded.hidesWhenInactive)
        decoded.delay = container.value(.delay, default: decoded.delay)
        decoded.hidesWhenTyping = container.value(.hidesWhenTyping, default: decoded.hidesWhenTyping)
        self = decoded
    }

    public var effectiveHidesWhenTyping: Bool {
        hidesWhenInactive && hidesWhenTyping
    }

    public func shouldHide(
        secondsSinceMovement: Double,
        secondsSinceKeyPress: Double,
        secondsSinceOwnShortcut: Double
    ) -> Bool {
        guard hidesWhenInactive else { return false }
        if secondsSinceMovement >= delay { return true }
        let isTyping = secondsSinceKeyPress < secondsSinceMovement && secondsSinceKeyPress < secondsSinceOwnShortcut
        return hidesWhenTyping && isTyping
    }
}
