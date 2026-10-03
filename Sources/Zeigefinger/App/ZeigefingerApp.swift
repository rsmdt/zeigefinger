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
            SettingsView(
                store: appDelegate.store, status: appDelegate.status, navigation: appDelegate.settingsNavigation)
        }
    }
}
