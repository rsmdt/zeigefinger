import SwiftUI
import ZeigefingerCore

struct ZeigefingerApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuContent(store: appDelegate.store, status: appDelegate.status, assistant: appDelegate.assistant)
        } label: {
            Image(
                nsImage: appDelegate.assistant.connectedAssistants.isEmpty
                    ? MenuBarIcon.image : MenuBarIcon.assistantImage
            )
            .accessibilityLabel(AppInfo.name)
        }
        Settings {
            SettingsView(
                store: appDelegate.store, status: appDelegate.status, navigation: appDelegate.settingsNavigation,
                assistant: appDelegate.assistant)
        }
        Window("Welcome to \(AppInfo.name)", id: Onboarding.windowID) {
            OnboardingView(status: appDelegate.status, store: appDelegate.store)
        }
        .windowResizability(.contentSize)
        .defaultLaunchBehavior(Onboarding.isCompleted ? .suppressed : .presented)
        .restorationBehavior(.disabled)
    }
}
