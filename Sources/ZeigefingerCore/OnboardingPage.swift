public enum OnboardingPage: Int, CaseIterable, Sendable {
    case welcome
    case highlight
    case ripple
    case spotlight
    case zoom
    case webcam
    case permissions

    public var next: OnboardingPage? {
        OnboardingPage(rawValue: rawValue + 1)
    }

    public var previous: OnboardingPage? {
        OnboardingPage(rawValue: rawValue - 1)
    }
}
