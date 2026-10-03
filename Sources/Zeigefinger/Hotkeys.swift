import AppKit
import KeyboardShortcuts
import SwiftUI
import ZeigefingerCore

@MainActor
extension KeyboardShortcuts.Name {
    static let toggleHighlight = Self("toggleHighlight", default: .init(.c, modifiers: [.control, .option]))
    static let toggleRipple = Self("toggleRipple", default: .init(.r, modifiers: [.control, .option]))
    static let toggleSpotlight = Self("toggleSpotlight", default: .init(.s, modifiers: [.control, .option]))
    static let toggleZoom = Self("toggleZoom", default: .init(.z, modifiers: [.control, .option]))
    static let toggleWebcam = Self("toggleWebcam", default: .init(.w, modifiers: [.control, .option]))
}

@MainActor
enum Hotkeys {
    static let toggles: [(name: KeyboardShortcuts.Name, title: String, setting: WritableKeyPath<AppSettings, Bool>)] = [
        (.toggleHighlight, "Cursor highlight", \.highlightEnabled),
        (.toggleRipple, "Click ripple", \.rippleEnabled),
        (.toggleSpotlight, "Spotlight", \.spotlightEnabled),
        (.toggleZoom, "Zoom", \.zoomEnabled),
        (.toggleWebcam, "Webcam bubble", \.webcamEnabled),
    ]

    private static let shortcutDidChange = Notification.Name("KeyboardShortcuts_shortcutByNameDidChange")

    static func register(store: SettingsStore, status: SystemStatus) {
        NotificationCenter.default.addObserver(forName: shortcutDidChange, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { status.shortcutRevision += 1 }
        }
        for toggle in toggles {
            KeyboardShortcuts.onKeyUp(for: toggle.name) { [store] in
                MainActor.assumeIsolated { store.settings[keyPath: toggle.setting].toggle() }
            }
        }
    }
}

extension View {
    @MainActor
    func globalShortcut(_ name: KeyboardShortcuts.Name) -> some View {
        keyboardShortcut(KeyboardShortcuts.getShortcut(for: name).flatMap(\.swiftUIShortcut))
    }
}

extension KeyboardShortcuts.Shortcut {
    var swiftUIShortcut: SwiftUI.KeyboardShortcut? {
        guard let keyCharacter = description.last, description.count - 1 == modifierSymbolCount else { return nil }
        var eventModifiers: EventModifiers = []
        if modifiers.contains(.control) { eventModifiers.insert(.control) }
        if modifiers.contains(.option) { eventModifiers.insert(.option) }
        if modifiers.contains(.shift) { eventModifiers.insert(.shift) }
        if modifiers.contains(.command) { eventModifiers.insert(.command) }
        return SwiftUI.KeyboardShortcut(KeyEquivalent(Character(keyCharacter.lowercased())), modifiers: eventModifiers)
    }

    private var modifierSymbolCount: Int {
        [NSEvent.ModifierFlags.control, .option, .shift, .command].filter { modifiers.contains($0) }.count
    }
}
