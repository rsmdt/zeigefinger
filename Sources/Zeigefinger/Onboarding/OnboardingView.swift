import AppKit
import KeyboardShortcuts
import SwiftUI
import ZeigefingerCore

struct OnboardingView: View {
    @Bindable var status: SystemStatus
    let store: SettingsStore
    @State private var page = OnboardingPage.welcome
    @Environment(\.dismissWindow) private var dismissWindow

    var body: some View {
        VStack(spacing: 0) {
            pageContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, 40)
            navigationBar
                .padding(20)
        }
        .frame(width: 560, height: 520)
        .background(CaptureExclusion())
        .onAppear {
            NSApp.activate()
            status.refresh()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            status.refresh()
        }
        .onChange(of: page) {
            if page == .permissions {
                Onboarding.isCompleted = true
            }
        }
    }

    @ViewBuilder
    private var pageContent: some View {
        if let feature = page.feature {
            FeaturePage(feature: feature, settings: store.settings)
        } else if page == .permissions {
            PermissionsPage(status: status)
        } else {
            WelcomePage()
        }
    }

    private var navigationBar: some View {
        HStack {
            if let previous = page.previous {
                Button("Back") { page = previous }
            }
            Spacer()
            if let next = page.next {
                Button("Continue") { page = next }
                    .keyboardShortcut(.defaultAction)
            } else {
                Button("Done") { dismissWindow(id: Onboarding.windowID) }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .controlSize(.large)
        .overlay {
            PageIndicator(current: page)
        }
    }
}

private struct PageIndicator: View {
    let current: OnboardingPage

    var body: some View {
        HStack(spacing: 8) {
            ForEach(OnboardingPage.allCases, id: \.self) { page in
                Circle()
                    .fill(page == current ? AnyShapeStyle(.primary) : AnyShapeStyle(.quaternary))
                    .frame(width: 7, height: 7)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(
            "Page \(current.rawValue + 1) of \(OnboardingPage.allCases.count)")
    }
}

private struct PageHeader: View {
    let title: String
    let text: String

    var body: some View {
        VStack(spacing: 10) {
            Text(title)
                .font(.largeTitle.bold())
            Text(text)
                .font(.title3)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct WelcomePage: View {
    var body: some View {
        VStack(spacing: 24) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 112, height: 112)
            PageHeader(
                title: "Welcome to \(AppInfo.name)",
                text:
                    "\(AppInfo.name) makes screen shares and recordings easier to follow. It draws on top of your screen, so any full-screen share or recording shows its effects."
            )
            Label("Everything runs on your Mac. Nothing you show or do leaves it.", systemImage: "lock.fill")
                .foregroundStyle(.secondary)
        }
    }
}

private struct FeaturePage: View {
    let feature: Feature
    let settings: AppSettings

    var body: some View {
        VStack(spacing: 20) {
            FeatureDemo(feature: feature, settings: settings)
            VStack(spacing: 10) {
                Label(feature.title, systemImage: feature.systemImage)
                    .font(.largeTitle.bold())
                    .labelStyle(TintedTitleLabelStyle(tint: feature.tint))
                Text(feature.summary)
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            LabeledContent("Shortcut") {
                ShortcutField(name: feature.shortcut)
                    .frame(width: 130)
            }
            .fixedSize()
        }
    }
}

private struct TintedTitleLabelStyle: LabelStyle {
    let tint: Color

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 12) {
            configuration.icon
                .foregroundStyle(tint)
            configuration.title
        }
    }
}

private struct ShortcutField: NSViewRepresentable {
    let name: KeyboardShortcuts.Name

    func makeNSView(context: Context) -> NSSearchField {
        let field = NSSearchField()
        field.isEditable = false
        field.isSelectable = false
        field.refusesFirstResponder = true
        field.alignment = .center
        (field.cell as? NSSearchFieldCell)?.searchButtonCell = nil
        (field.cell as? NSSearchFieldCell)?.cancelButtonCell = nil
        return field
    }

    func updateNSView(_ field: NSSearchField, context: Context) {
        field.stringValue = name.shortcut.map(String.init(describing:)) ?? "None"
    }
}

private struct PermissionsPage: View {
    let status: SystemStatus

    var body: some View {
        VStack(spacing: 24) {
            PageHeader(
                title: "Permissions",
                text: "Two features need macOS permissions. Allow them now, or later when you turn them on."
            )
            VStack(spacing: 0) {
                OnboardingPermissionRow(permission: .camera, status: status)
                Divider()
                OnboardingPermissionRow(permission: .screenRecording, status: status)
            }
            .padding(.horizontal, 16)
            .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 12))
            Text(
                "\(Feature.highlight.title), \(Feature.ripple.title) and \(Feature.spotlight.title) need no permissions. You can review permissions anytime in Settings."
            )
            .font(.callout)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
        }
    }
}

private struct OnboardingPermissionRow: View {
    let permission: Permission
    let status: SystemStatus

    var body: some View {
        let state = status.state(of: permission)
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(permission.title)
                    .font(.headline)
                Text("Used by \(permission.feature.title).")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Label(state.title, systemImage: state.systemImage)
                .foregroundStyle(state.color)
            if state == .notAsked {
                Button("Allow…") { request() }
            } else {
                PermissionActionButton(state: state, settingsURL: permission.settingsURL)
            }
        }
        .padding(.vertical, 12)
    }

    private func request() {
        switch permission {
        case .camera:
            Task { _ = await status.requestCamera() }
        case .screenRecording:
            _ = status.requestScreenRecording()
        }
    }
}

extension Permission {
    fileprivate var title: String {
        switch self {
        case .camera: "Camera"
        case .screenRecording: "Screen Recording"
        }
    }

    fileprivate var feature: Feature {
        switch self {
        case .camera: .webcam
        case .screenRecording: .zoom
        }
    }
}
