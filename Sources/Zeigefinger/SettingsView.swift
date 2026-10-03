import AppKit
import AVFoundation
import KeyboardShortcuts
import Observation
import SwiftUI
import ZeigefingerCore

enum SettingsSection: String, CaseIterable, Identifiable {
    case general
    case cursor
    case ripple
    case spotlight
    case zoom
    case webcam

    var id: Self { self }

    var title: String {
        switch self {
        case .general: "General"
        case .cursor: Feature.highlight.title
        case .ripple: Feature.ripple.title
        case .spotlight: Feature.spotlight.title
        case .zoom: Feature.zoom.title
        case .webcam: Feature.webcam.title
        }
    }

    var systemImage: String {
        switch self {
        case .general: "gearshape.fill"
        case .cursor: "cursorarrow.rays"
        case .ripple: "dot.radiowaves.left.and.right"
        case .spotlight: "circle.dashed"
        case .zoom: "plus.magnifyingglass"
        case .webcam: "web.camera.fill"
        }
    }

    var tint: Color {
        switch self {
        case .general: .gray
        case .cursor: .yellow
        case .ripple: .blue
        case .spotlight: .indigo
        case .zoom: .teal
        case .webcam: .pink
        }
    }

    static let features: [SettingsSection] = [.cursor, .ripple, .spotlight, .zoom, .webcam]
}

@MainActor
@Observable
final class SettingsNavigation {
    var section: SettingsSection? = .general
}

struct SettingsView: View {
    @Bindable var store: SettingsStore
    let status: SystemStatus
    @Bindable var navigation: SettingsNavigation

    var body: some View {
        NavigationSplitView {
            List(selection: $navigation.section) {
                Section {
                    SidebarRow(section: .general)
                }
                Section {
                    ForEach(SettingsSection.features) { section in
                        SidebarRow(section: section)
                    }
                }
            }
            .navigationSplitViewColumnWidth(200)
            .toolbar(removing: .sidebarToggle)
        } detail: {
            detail(for: navigation.section ?? .general)
                .formStyle(.grouped)
                .navigationTitle((navigation.section ?? .general).title)
        }
        .frame(width: 720, height: 500)
        .background(CaptureExclusion())
        .onAppear {
            NSApp.activate()
            status.refresh()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            status.refresh()
        }
    }

    @ViewBuilder
    private func detail(for section: SettingsSection) -> some View {
        switch section {
        case .general: generalPane
        case .cursor: cursorPane
        case .ripple: ripplePane
        case .spotlight: spotlightPane
        case .zoom: zoomPane
        case .webcam: webcamPane
        }
    }

    private var cursorPane: some View {
        Form {
            Section {
                FeatureToggle(
                    .highlight,
                    detail: "A shape that follows the pointer on every display.",
                    isOn: $store.settings.highlightEnabled
                )
            }
            ResettableSection("Appearance", reset: { store.reset(.highlightAppearance) }) {
                Picker("Shape", selection: $store.settings.highlight.shape) {
                    ForEach(HighlightShape.allCases, id: \.self) { shape in
                        Text(shape.rawValue.capitalized).tag(shape)
                    }
                }
                Toggle("Fill", isOn: $store.settings.highlight.isFilled)
                    .toggleStyle(.switch)
                ColorPicker("Color", selection: colorBinding(\.highlight.color), supportsOpacity: false)
                SliderRow("Size", value: $store.settings.highlight.size, in: HighlightSettings.sizeRange)
                SliderRow("Opacity", value: $store.settings.highlight.opacity, in: HighlightSettings.opacityRange)
            }
            ResettableSection("Hiding", reset: { store.reset(.hiding) }) {
                Toggle(isOn: $store.settings.hiding.hidesWhenInactive) {
                    Text("Hide when inactive")
                    Text("The highlight fades out when the pointer stops moving.")
                }
                .toggleStyle(.switch)
                Group {
                    LabeledContent {
                        HStack {
                            Slider(value: $store.settings.hiding.delay, in: HidingSettings.delayRange, step: 1)
                                .frame(width: 180)
                            Text(store.settings.hiding.delay.formatted(.number.precision(.fractionLength(0))) + " s")
                                .monospacedDigit()
                                .frame(width: 44, alignment: .trailing)
                        }
                    } label: {
                        Text("After")
                            .padding(.leading, 20)
                    }
                    Toggle(isOn: hidesWhenTyping) {
                        Text("Hide instantly when typing")
                        Text("The highlight disappears as soon as macOS hides the pointer while you type.")
                    }
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .padding(.leading, 20)
                }
                .disabled(!store.settings.hiding.hidesWhenInactive)
            }
        }
    }

    private var ripplePane: some View {
        Form {
            Section {
                FeatureToggle(
                    .ripple,
                    detail: "An expanding ring on every mouse down. Needs no permission.",
                    isOn: $store.settings.rippleEnabled
                )
            }
            ResettableSection("Appearance", reset: { store.reset(.rippleAppearance) }) {
                SliderRow("Size", value: $store.settings.ripple.size, in: RippleSettings.sizeRange)
                ColorPicker("Left click", selection: colorBinding(\.ripple.leftColor), supportsOpacity: false)
                ColorPicker("Right click", selection: colorBinding(\.ripple.rightColor), supportsOpacity: false)
            }
        }
    }

    private var spotlightPane: some View {
        Form {
            Section {
                FeatureToggle(
                    .spotlight,
                    detail: "Dims the screen except a soft circle around the pointer.",
                    isOn: $store.settings.spotlightEnabled
                )
            }
            ResettableSection("Appearance", reset: { store.reset(.spotlightAppearance) }) {
                SliderRow("Size", value: $store.settings.spotlight.radius, in: SpotlightSettings.radiusRange)
                SliderRow("Dim strength", value: $store.settings.spotlight.dim, in: SpotlightSettings.dimRange)
                SliderRow("Edge softness", value: $store.settings.spotlight.softness, in: SpotlightSettings.softnessRange)
            }
        }
    }

    private var zoomPane: some View {
        Form {
            Section {
                FeatureToggle(
                    .zoom,
                    detail: "Magnifies the area around the pointer. Needs Screen Recording, asked when you enable it.",
                    isOn: $store.settings.zoomEnabled
                )
                if let zoomProblem = status.zoomProblem {
                    LabeledContent {
                        PermissionActionButton(state: status.screenRecording, settingsURL: Permissions.screenRecordingSettingsURL)
                    } label: {
                        Text(zoomProblem)
                            .foregroundStyle(.red)
                    }
                }
            }
            ResettableSection("Magnification", reset: { store.reset(.zoomMagnification) }) {
                LabeledContent("Level") {
                    HStack {
                        Slider(value: $store.settings.zoom.level, in: ZoomSettings.levelRange, step: 0.25)
                            .frame(width: 180)
                        Text(store.settings.zoom.level.formatted(.number.precision(.fractionLength(2))) + "×")
                            .monospacedDigit()
                            .frame(width: 44, alignment: .trailing)
                    }
                }
            }
        }
    }

    private var webcamPane: some View {
        Form {
            Section {
                FeatureToggle(
                    .webcam,
                    detail: "Your camera in a draggable bubble. Needs Camera access, asked when you enable it.",
                    isOn: $store.settings.webcamEnabled
                )
                if let webcamProblem = status.webcamProblem {
                    LabeledContent {
                        PermissionActionButton(state: status.camera, settingsURL: Permissions.cameraSettingsURL)
                    } label: {
                        Text(webcamProblem)
                            .foregroundStyle(.red)
                    }
                }
            }
            ResettableSection("Camera", reset: { store.reset(.webcamCamera) }) {
                Picker("Camera", selection: $store.settings.webcam.cameraID) {
                    Text("System default").tag(String?.none)
                    ForEach(status.cameras, id: \.uniqueID) { camera in
                        Text(camera.localizedName).tag(Optional(camera.uniqueID))
                    }
                }
                Toggle(isOn: $store.settings.webcam.isMirrored) {
                    Text("Mirror")
                    Text("Shows you as you see yourself in a mirror.")
                }
                .toggleStyle(.switch)
            }
            ResettableSection("Bubble", reset: { store.reset(.webcamBubble) }) {
                Picker("Shape", selection: $store.settings.webcam.shape) {
                    Text("Circle").tag(BubbleShape.circle)
                    Text("Rounded rectangle").tag(BubbleShape.roundedRectangle)
                }
                SliderRow("Size", value: $store.settings.webcam.size, in: WebcamSettings.sizeRange)
            }
        }
    }

    private var generalPane: some View {
        Form {
            Section {
                Toggle(isOn: Binding(get: { status.startsAtLogin }, set: { status.setStartsAtLogin($0) })) {
                    Text("Start at login")
                    Text("Opens \(AppInfo.name) in the menu bar when you log in.")
                }
                .toggleStyle(.switch)
            }
            Section {
                ForEach(Feature.allCases, id: \.self) { feature in
                    KeyboardShortcuts.Recorder(feature.title, name: feature.shortcut)
                }
            } header: {
                ResettableHeader("Shortcuts", reset: Hotkeys.resetToDefaults)
            } footer: {
                Text("Each shortcut enables or disables its feature from any app.")
                    .foregroundStyle(.secondary)
            }
            Section {
                PermissionRow(
                    title: "Camera",
                    detail: "Used by \(Feature.webcam.title). Asked when you enable it.",
                    state: status.camera,
                    settingsURL: Permissions.cameraSettingsURL
                )
                PermissionRow(
                    title: "Screen Recording",
                    detail: "Used by \(Feature.zoom.title). Asked when you enable it.",
                    state: status.screenRecording,
                    settingsURL: Permissions.screenRecordingSettingsURL
                )
            } header: {
                Text("Permissions")
            } footer: {
                Text("\(Feature.highlight.title), \(Feature.ripple.title) and \(Feature.spotlight.title) need no permissions.")
                    .foregroundStyle(.secondary)
            }
            Section {
                LabeledContent {
                    Button("Reset All Settings…", action: confirmResetAll)
                } label: {
                    Text("Reset all settings")
                    Text("Returns every setting and shortcut to its default. Start at login and permissions stay as they are.")
                }
            }
        }
    }

    private func confirmResetAll() {
        let alert = NSAlert()
        alert.messageText = "Reset all settings?"
        alert.informativeText = "Every setting and shortcut returns to its default. Start at login and permissions stay as they are."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Reset")
        alert.addButton(withTitle: "Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        store.resetAll()
        Hotkeys.resetToDefaults()
    }

    private var hidesWhenTyping: Binding<Bool> {
        Binding(
            get: { store.settings.hiding.hidesWhenInactive && store.settings.hiding.hidesWhenPointerHidden },
            set: { store.settings.hiding.hidesWhenPointerHidden = $0 }
        )
    }

    private func colorBinding(_ keyPath: WritableKeyPath<AppSettings, RGBAColor>) -> Binding<Color> {
        Binding(
            get: { Color(nsColor: NSColor(store.settings[keyPath: keyPath])) },
            set: { store.settings[keyPath: keyPath] = NSColor($0).rgbaColor }
        )
    }
}

private struct SidebarRow: View {
    let section: SettingsSection

    var body: some View {
        Label {
            Text(section.title)
        } icon: {
            Image(systemName: section.systemImage)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(section.tint.gradient, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .tag(section)
    }
}

private struct FeatureToggle: View {
    let feature: Feature
    let detail: String
    @Binding var isOn: Bool

    init(_ feature: Feature, detail: String, isOn: Binding<Bool>) {
        self.feature = feature
        self.detail = detail
        _isOn = isOn
    }

    var body: some View {
        Toggle(isOn: $isOn) {
            Text(feature.enableTitle)
            Text(detail)
        }
        .toggleStyle(.switch)
    }
}

private struct ResettableSection<Content: View>: View {
    let title: String
    let reset: () -> Void
    @ViewBuilder let content: Content

    init(_ title: String, reset: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.title = title
        self.reset = reset
        self.content = content()
    }

    var body: some View {
        Section {
            content
        } header: {
            ResettableHeader(title, reset: reset)
        }
    }
}

private struct ResettableHeader: View {
    let title: String
    let reset: () -> Void

    init(_ title: String, reset: @escaping () -> Void) {
        self.title = title
        self.reset = reset
    }

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Button("Reset", action: reset)
                .buttonStyle(.link)
                .controlSize(.small)
        }
    }
}

private struct SliderRow: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>

    init(_ title: String, value: Binding<Double>, in range: ClosedRange<Double>) {
        self.title = title
        _value = value
        self.range = range
    }

    var body: some View {
        LabeledContent(title) {
            Slider(value: $value, in: range)
                .frame(width: 220)
        }
    }
}

private struct CaptureExclusion: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        WindowSharingDisabler()
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}

private final class WindowSharingDisabler: NSView {
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.sharingType = .none
    }
}
