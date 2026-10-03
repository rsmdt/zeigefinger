import KeyboardShortcuts
import ZeigefingerCore

enum Feature: CaseIterable {
    case highlight
    case ripple
    case spotlight
    case zoom
    case webcam

    var title: String {
        switch self {
        case .highlight: "Cursor Highlight"
        case .ripple: "Click Ripple"
        case .spotlight: "Spotlight"
        case .zoom: "Zoom Screen"
        case .webcam: "Webcam Bubble"
        }
    }

    var enableTitle: String {
        "Enable \(title.lowercased())"
    }

    var setting: WritableKeyPath<AppSettings, Bool> {
        switch self {
        case .highlight: \.highlightEnabled
        case .ripple: \.rippleEnabled
        case .spotlight: \.spotlightEnabled
        case .zoom: \.zoomEnabled
        case .webcam: \.webcamEnabled
        }
    }

    @MainActor
    var shortcut: KeyboardShortcuts.Name {
        switch self {
        case .highlight: .toggleHighlight
        case .ripple: .toggleRipple
        case .spotlight: .toggleSpotlight
        case .zoom: .toggleZoom
        case .webcam: .toggleWebcam
        }
    }
}
