import AppKit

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

    func applicationWillTerminate(_ notification: Notification) {
        store.save()
    }

    func applicationDidChangeScreenParameters(_ notification: Notification) {
        overlayController?.screensChanged()
        webcamController?.screensChanged()
    }
}
