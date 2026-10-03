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
            SettingsView(store: appDelegate.store, status: appDelegate.status)
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = SettingsStore()
    let status = SystemStatus()
    private var overlayController: OverlayController?
    private var webcamController: WebcamController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        overlayController = OverlayController(store: store)
        webcamController = WebcamController(store: store)
        Hotkeys.register(store: store, status: status)
    }
}

struct MenuContent: View {
    @Bindable var store: SettingsStore
    let status: SystemStatus

    var body: some View {
        let _ = status.shortcutRevision
        Toggle("Cursor Highlight", isOn: $store.settings.highlightEnabled)
            .globalShortcut(.toggleHighlight)
        Toggle("Click Ripple", isOn: $store.settings.rippleEnabled)
            .globalShortcut(.toggleRipple)
        Toggle("Spotlight", isOn: $store.settings.spotlightEnabled)
            .globalShortcut(.toggleSpotlight)
        Toggle("Zoom", isOn: $store.settings.zoomEnabled)
            .globalShortcut(.toggleZoom)
        Toggle("Webcam Bubble", isOn: $store.settings.webcamEnabled)
            .globalShortcut(.toggleWebcam)
        Divider()
        SettingsLink {
            Text("Settings…")
        }
        .keyboardShortcut(",")
        Divider()
        Button("Quit \(AppInfo.name)") {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
    }
}
