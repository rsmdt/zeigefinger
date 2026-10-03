import SwiftUI
import ZeigefingerCore

struct MenuContent: View {
    @Bindable var store: SettingsStore
    let status: SystemStatus

    var body: some View {
        let _ = status.shortcutRevision
        ForEach(Feature.allCases, id: \.self) { feature in
            Toggle(feature.title, isOn: store.binding(feature.setting))
                .globalShortcut(feature.shortcut)
            if feature == .zoom, let zoomProblem = status.zoomProblem {
                Text(zoomProblem)
                PermissionActionButton(state: status.screenRecording, settingsURL: Permissions.screenRecordingSettingsURL)
            }
            if feature == .webcam, let webcamProblem = status.webcamProblem {
                Text(webcamProblem)
                PermissionActionButton(state: status.camera, settingsURL: Permissions.cameraSettingsURL)
            }
        }
        Divider()
        Toggle("Start at Login", isOn: Binding(get: { status.startsAtLogin }, set: { status.setStartsAtLogin($0) }))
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
