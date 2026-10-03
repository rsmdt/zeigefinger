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
        let defaults = HidingSettings()
        hidesWhenInactive = (try? container.decodeIfPresent(Bool.self, forKey: .hidesWhenInactive)) ?? defaults.hidesWhenInactive
        delay = ((try? container.decodeIfPresent(Double.self, forKey: .delay)) ?? defaults.delay).clamped(to: Self.delayRange)
        hidesWhenTyping = (try? container.decodeIfPresent(Bool.self, forKey: .hidesWhenTyping)) ?? defaults.hidesWhenTyping
    }

    public func shouldHide(secondsSinceMovement: Double, isTyping: Bool) -> Bool {
        guard hidesWhenInactive else { return false }
        if secondsSinceMovement >= delay { return true }
        return hidesWhenTyping && isTyping
    }

    public static func isTyping(
        secondsSinceKeyPress: Double,
        secondsSinceMovement: Double,
        secondsSinceOwnShortcut: Double
    ) -> Bool {
        secondsSinceKeyPress < secondsSinceMovement && secondsSinceKeyPress < secondsSinceOwnShortcut
    }
}
