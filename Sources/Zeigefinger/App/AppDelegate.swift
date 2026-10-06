import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = SettingsStore()
    let status = SystemStatus()
    let settingsNavigation = SettingsNavigation()
    lazy var assistant = AssistantController(store: store)
    private var assistantServer: AssistantServer?
    private var overlayController: OverlayController?
    private var webcamController: WebcamController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        overlayController = OverlayController(store: store, status: status, assistant: assistant)
        webcamController = WebcamController(store: store, status: status)
        Hotkeys.register(store: store)
        assistantServer = AssistantServer(controller: assistant)
        assistantServer?.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        store.save()
        assistantServer?.stop()
    }

    func applicationDidChangeScreenParameters(_ notification: Notification) {
        overlayController?.screensChanged()
        webcamController?.screensChanged()
    }
}
