import Foundation
import Observation
import SwiftUI
import ZeigefingerCore

@MainActor
@Observable
final class SettingsStore {
    private static let defaultsKey = "settings"
    private static let saveDelay: Duration = .milliseconds(500)

    private var pendingSave: Task<Void, Never>?

    var settings: AppSettings {
        didSet { scheduleSave() }
    }

    init() {
        settings = AppSettings.decoded(from: UserDefaults.standard.data(forKey: Self.defaultsKey))
    }

    func save() {
        pendingSave?.cancel()
        pendingSave = nil
        guard let data = settings.encoded() else { return }
        UserDefaults.standard.set(data, forKey: Self.defaultsKey)
    }

    private func scheduleSave() {
        pendingSave?.cancel()
        pendingSave = Task { [weak self] in
            try? await Task.sleep(for: Self.saveDelay)
            guard !Task.isCancelled else { return }
            self?.save()
        }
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
