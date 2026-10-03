public enum SettingsGroup: CaseIterable, Sendable {
    case highlightAppearance
    case rippleAppearance
    case spotlightAppearance
    case zoomMagnification
    case webcamCamera
    case webcamBubble
    case hiding

    public func reset(_ settings: inout AppSettings) {
        let defaults = AppSettings()
        switch self {
        case .highlightAppearance:
            settings.highlight = defaults.highlight
        case .rippleAppearance:
            settings.ripple = defaults.ripple
        case .spotlightAppearance:
            settings.spotlight = defaults.spotlight
        case .zoomMagnification:
            settings.zoom = defaults.zoom
        case .webcamCamera:
            settings.webcam.cameraID = defaults.webcam.cameraID
            settings.webcam.isMirrored = defaults.webcam.isMirrored
        case .webcamBubble:
            settings.webcam.shape = defaults.webcam.shape
            settings.webcam.size = defaults.webcam.size
        case .hiding:
            settings.hiding = defaults.hiding
        }
    }
}
