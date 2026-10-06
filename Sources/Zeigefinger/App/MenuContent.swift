import KeyboardShortcuts
import SwiftUI
import ZeigefingerCore

struct MenuContent: View {
    @Bindable var store: SettingsStore
    @Bindable var status: SystemStatus
    let assistant: AssistantController
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        ForEach(Feature.allCases, id: \.self) { feature in
            Toggle(feature.title, isOn: store.binding(feature.setting))
                .globalKeyboardShortcut(feature.shortcut)
            FeatureProblemMenuItems(feature: feature, status: status)
        }
        if !assistant.connectedAssistants.isEmpty {
            Divider()
            Text("Assistant connected: \(Set(assistant.connectedAssistants).sorted().formatted(.list(type: .and)))")
        }
        Divider()
        Toggle("Start at Login", isOn: $status.startsAtLogin)
        Button("Show Onboarding") {
            NSApp.activate()
            openWindow(id: Onboarding.windowID)
        }
        SettingsLink {
            Text("Settings…")
        }
        .keyboardShortcut(",")
        Button("Quit \(AppInfo.name)") {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
    }
}
