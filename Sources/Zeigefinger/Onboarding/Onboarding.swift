import Foundation
import ZeigefingerCore

@MainActor
enum Onboarding {
    static let windowID = "onboarding"
    private static let completedKey = "onboardingCompleted"

    static var isCompleted: Bool {
        get { UserDefaults.standard.bool(forKey: completedKey) }
        set { UserDefaults.standard.set(newValue, forKey: completedKey) }
    }
}

extension OnboardingPage {
    var feature: Feature? {
        switch self {
        case .highlight: .highlight
        case .ripple: .ripple
        case .spotlight: .spotlight
        case .zoom: .zoom
        case .webcam: .webcam
        case .welcome, .permissions: nil
        }
    }
}

extension Feature {
    var summary: String {
        switch self {
        case .highlight:
            "A circle or rounded square around the pointer, filled or outlined, in any color and size. Fades out when the pointer rests or while you type."
        case .ripple:
            "An animated ring on every click, with separate colors for left and right."
        case .spotlight:
            "Dims the screen except a soft circle around the pointer."
        case .zoom:
            "Magnifies the area around the pointer, 1.5× to 4×, as a lens or the whole screen, following it smoothly."
        case .webcam:
            "Your camera in a draggable bubble that snaps to the screen corners, with mirroring and a camera picker."
        }
    }
}
