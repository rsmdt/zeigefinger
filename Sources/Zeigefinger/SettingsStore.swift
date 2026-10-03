import Foundation
import Observation
import ZeigefingerCore

@MainActor
@Observable
final class SettingsStore {
    private static let defaultsKey = "settings"

    var settings: AppSettings {
        didSet { UserDefaults.standard.set(settings.encoded(), forKey: Self.defaultsKey) }
    }

    init() {
        settings = AppSettings.decoded(from: UserDefaults.standard.data(forKey: Self.defaultsKey))
    }
}
