import SwiftUI
import ZeigefingerCore

struct MenuContent: View {
    @Bindable var store: SettingsStore
    @Bindable var status: SystemStatus

    var body: some View {
        let _ = status.shortcutRevision
        ForEach(Feature.allCases, id: \.self) { feature in
            Toggle(feature.title, isOn: store.binding(feature.setting))
                .globalShortcut(feature.shortcut)
            FeatureProblemMenuItems(feature: feature, status: status)
        }
        Divider()
        Toggle("Start at Login", isOn: $status.startsAtLogin)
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
