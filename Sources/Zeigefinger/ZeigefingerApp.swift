import SwiftUI
import ZeigefingerCore

@main
struct ZeigefingerApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate

    var body: some Scene {
        MenuBarExtra(AppInfo.name, systemImage: "cursorarrow.rays") {
            MenuContent(store: appDelegate.store, status: appDelegate.status)
        }
        Settings {
            SettingsView(store: appDelegate.store, status: appDelegate.status, navigation: appDelegate.settingsNavigation)
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = SettingsStore()
    let status = SystemStatus()
    let settingsNavigation = SettingsNavigation()
    private var overlayController: OverlayController?
    private var webcamController: WebcamController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        overlayController = OverlayController(store: store, status: status)
        webcamController = WebcamController(store: store, status: status)
        Hotkeys.register(store: store, status: status)
    }
}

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
