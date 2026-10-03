import Foundation

public struct AppSettings: Codable, Equatable, Sendable {
    public var highlightEnabled = true
    public var highlight = HighlightSettings()
    public var rippleEnabled = true
    public var ripple = RippleSettings()
    public var spotlightEnabled = false
    public var spotlight = SpotlightSettings()
    public var webcamEnabled = false
    public var webcam = WebcamSettings()
    public var zoomEnabled = false
    public var zoom = ZoomSettings()
    public var hiding = HidingSettings()

    public init() {}

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = AppSettings()
        highlightEnabled = (try? container.decodeIfPresent(Bool.self, forKey: .highlightEnabled)) ?? defaults.highlightEnabled
        highlight = (try? container.decodeIfPresent(HighlightSettings.self, forKey: .highlight)) ?? defaults.highlight
        rippleEnabled = (try? container.decodeIfPresent(Bool.self, forKey: .rippleEnabled)) ?? defaults.rippleEnabled
        ripple = (try? container.decodeIfPresent(RippleSettings.self, forKey: .ripple)) ?? defaults.ripple
        spotlightEnabled = (try? container.decodeIfPresent(Bool.self, forKey: .spotlightEnabled)) ?? defaults.spotlightEnabled
        spotlight = (try? container.decodeIfPresent(SpotlightSettings.self, forKey: .spotlight)) ?? defaults.spotlight
        webcamEnabled = (try? container.decodeIfPresent(Bool.self, forKey: .webcamEnabled)) ?? defaults.webcamEnabled
        webcam = (try? container.decodeIfPresent(WebcamSettings.self, forKey: .webcam)) ?? defaults.webcam
        zoomEnabled = (try? container.decodeIfPresent(Bool.self, forKey: .zoomEnabled)) ?? defaults.zoomEnabled
        zoom = (try? container.decodeIfPresent(ZoomSettings.self, forKey: .zoom)) ?? defaults.zoom
        hiding = (try? container.decodeIfPresent(HidingSettings.self, forKey: .hiding)) ?? defaults.hiding
    }

    public static func decoded(from data: Data?) -> AppSettings {
        guard let data, let settings = try? JSONDecoder().decode(AppSettings.self, from: data) else {
            return AppSettings()
        }
        return settings
    }

    public func encoded() -> Data {
        (try? JSONEncoder().encode(self)) ?? Data()
    }
}
