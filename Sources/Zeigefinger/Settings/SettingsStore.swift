import Foundation
import Observation
import SwiftUI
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

    func reset(_ group: SettingsGroup) {
        group.reset(&settings)
    }

    func resetAll() {
        settings = AppSettings()
    }

    func binding<Value>(_ keyPath: WritableKeyPath<AppSettings, Value>) -> Binding<Value> {
        Binding(
            get: { self.settings[keyPath: keyPath] },
            set: { self.settings[keyPath: keyPath] = $0 }
        )
    }
}
