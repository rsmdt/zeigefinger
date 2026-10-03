import AppKit
import KeyboardShortcuts
import ZeigefingerCore

extension KeyboardShortcuts.Name {
    static let toggleHighlight = Self("toggleHighlight", initial: .init(.c, modifiers: [.control, .option]))
    static let toggleRipple = Self("toggleRipple", initial: .init(.r, modifiers: [.control, .option]))
    static let toggleSpotlight = Self("toggleSpotlight", initial: .init(.s, modifiers: [.control, .option]))
    static let toggleZoom = Self("toggleZoom", initial: .init(.z, modifiers: [.control, .option]))
    static let toggleWebcam = Self("toggleWebcam", initial: .init(.w, modifiers: [.control, .option]))
}

@MainActor
enum Hotkeys {
    static func resetToDefaults() {
        KeyboardShortcuts.reset(Feature.allCases.map(\.shortcut))
    }

    static func register(store: SettingsStore) {
        for feature in Feature.allCases {
            KeyboardShortcuts.onKeyUp(for: feature.shortcut) { [store] in
                KeyboardActivity.ownShortcutUsed()
                MainActor.assumeIsolated { store.settings[keyPath: feature.setting].toggle() }
            }
        }
    }
}
