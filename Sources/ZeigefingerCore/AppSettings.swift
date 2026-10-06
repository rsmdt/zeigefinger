import Foundation

public struct AppSettings: Codable, Equatable, Sendable {
    public var highlightEnabled = false
    public var highlight = HighlightSettings()
    public var rippleEnabled = false
    public var ripple = RippleSettings()
    public var spotlightEnabled = false
    public var spotlight = SpotlightSettings()
    public var webcamEnabled = false
    public var webcam = WebcamSettings()
    public var zoomEnabled = false
    public var zoom = ZoomSettings()
    public var hiding = HidingSettings()
    public var assistantEnabled = false

    public init() {}

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = AppSettings()
        highlightEnabled = container.value(.highlightEnabled, default: defaults.highlightEnabled)
        highlight = container.value(.highlight, default: defaults.highlight)
        rippleEnabled = container.value(.rippleEnabled, default: defaults.rippleEnabled)
        ripple = container.value(.ripple, default: defaults.ripple)
        spotlightEnabled = container.value(.spotlightEnabled, default: defaults.spotlightEnabled)
        spotlight = container.value(.spotlight, default: defaults.spotlight)
        webcamEnabled = container.value(.webcamEnabled, default: defaults.webcamEnabled)
        webcam = container.value(.webcam, default: defaults.webcam)
        zoomEnabled = container.value(.zoomEnabled, default: defaults.zoomEnabled)
        zoom = container.value(.zoom, default: defaults.zoom)
        hiding = container.value(.hiding, default: defaults.hiding)
        assistantEnabled = container.value(.assistantEnabled, default: defaults.assistantEnabled)
    }

    public static func decoded(from data: Data?) -> AppSettings {
        guard let data, let settings = try? JSONDecoder().decode(AppSettings.self, from: data) else {
            return AppSettings()
        }
        return settings
    }

    public func encoded() -> Data? {
        try? JSONEncoder().encode(self)
    }
}
