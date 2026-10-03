import SwiftUI
import ZeigefingerCore

@main
struct ZeigefingerApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuContent(store: appDelegate.store, status: appDelegate.status)
        } label: {
            Image(nsImage: MenuBarIcon.image)
                .accessibilityLabel(AppInfo.name)
        }
        Settings {
            SettingsView(
                store: appDelegate.store, status: appDelegate.status, navigation: appDelegate.settingsNavigation)
        }
    }
}
