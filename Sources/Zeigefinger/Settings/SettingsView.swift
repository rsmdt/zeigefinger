import AppKit
import AVFoundation
import KeyboardShortcuts
import SwiftUI
import ZeigefingerCore

struct SettingsView: View {
    @Bindable var store: SettingsStore
    @Bindable var status: SystemStatus
    @Bindable var navigation: SettingsNavigation
    let assistant: AssistantController

    var body: some View {
        NavigationSplitView {
            List(selection: $navigation.section) {
                Section {
                    SidebarRow(section: .general)
                }
                Section {
                    ForEach(Feature.allCases, id: \.self) { feature in
                        SidebarRow(section: .feature(feature))
                    }
                }
                Section {
                    SidebarRow(section: .assistant)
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
        case .feature(.highlight): cursorPane
        case .feature(.ripple): ripplePane
        case .feature(.spotlight): spotlightPane
        case .feature(.zoom): zoomPane
        case .feature(.webcam): webcamPane
        case .assistant: AssistantSettingsPane(store: store, status: status, assistant: assistant)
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
                    SliderRow(
                        "After",
                        value: $store.settings.hiding.delay,
                        in: HidingSettings.delayRange,
                        step: 1,
                        isIndented: true
                    ) { $0.formatted(.number.precision(.fractionLength(0))) + " s" }
                    Toggle(isOn: hidesWhenTyping) {
                        Text("Hide instantly when typing")
                        Text("The highlight disappears as soon as you start typing.")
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
                SliderRow(
                    "Edge softness", value: $store.settings.spotlight.softness, in: SpotlightSettings.softnessRange)
            }
        }
    }

    private var zoomPane: some View {
        Form {
            Section {
                FeatureToggle(
                    .zoom,
                    detail:
                        "Magnifies the area around the pointer, in a lens or across the screen. Needs Screen Recording, asked when you enable it.",
                    isOn: $store.settings.zoomEnabled
                )
                FeatureProblemRow(feature: .zoom, status: status)
            }
            ResettableSection("Magnification", reset: { store.reset(.zoomMagnification) }) {
                SliderRow("Level", value: $store.settings.zoom.level, in: ZoomSettings.levelRange, step: 0.25) {
                    $0.formatted(.number.precision(.fractionLength(2))) + "×"
                }
                Toggle(isOn: $store.settings.zoom.usesLens) {
                    Text("Use lens for zoom")
                    Text("Magnifies only a lens at the pointer instead of the whole screen.")
                }
                Group {
                    Picker("Lens effect", selection: $store.settings.zoom.lensEffect) {
                        Text("Loupe").tag(LensEffect.loupe)
                        Text("Fisheye").tag(LensEffect.fisheye)
                    }
                    Picker("Lens shape", selection: $store.settings.zoom.lensShape) {
                        Text("Circle").tag(LensShape.circle)
                        Text("Rounded square").tag(LensShape.roundedSquare)
                    }
                    SliderRow("Lens size", value: $store.settings.zoom.lensSize, in: ZoomSettings.lensSizeRange)
                }
                .padding(.leading, 20)
                .disabled(!store.settings.zoom.usesLens)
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
                FeatureProblemRow(feature: .webcam, status: status)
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
                Toggle(isOn: $status.startsAtLogin) {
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
                    detail: "Used by \(Feature.zoom.title) and assistant mode. Asked when you enable either.",
                    state: status.screenRecording,
                    settingsURL: Permissions.screenRecordingSettingsURL
                )
                PermissionRow(
                    title: "Accessibility",
                    detail: "Used by assistant mode. Asked when you enable it.",
                    state: status.accessibility,
                    settingsURL: Permissions.accessibilitySettingsURL
                )
            } header: {
                Text("Permissions")
            } footer: {
                Text(
                    "\(Feature.highlight.title), \(Feature.ripple.title) and \(Feature.spotlight.title) need no permissions."
                )
                .foregroundStyle(.secondary)
            }
            Section {
                LabeledContent {
                    Button("Reset All Settings…") { navigation.isConfirmingResetAll = true }
                } label: {
                    Text("Reset all settings")
                    Text(
                        "Returns every setting and shortcut to its default. Start at login and permissions stay as they are."
                    )
                }
            }
        }
        .confirmationDialog("Reset all settings?", isPresented: $navigation.isConfirmingResetAll) {
            Button("Reset", role: .destructive) {
                store.resetAll()
                Hotkeys.resetToDefaults()
            }
        } message: {
            Text("Every setting and shortcut returns to its default. Start at login and permissions stay as they are.")
        }
    }

    private var hidesWhenTyping: Binding<Bool> {
        Binding(
            get: { store.settings.hiding.effectiveHidesWhenTyping },
            set: { store.settings.hiding.hidesWhenTyping = $0 }
        )
    }

    private func colorBinding(_ keyPath: WritableKeyPath<AppSettings, RGBAColor>) -> Binding<Color> {
        Binding(
            get: { Color(nsColor: NSColor(store.settings[keyPath: keyPath])) },
            set: { store.settings[keyPath: keyPath] = NSColor($0).rgbaColor }
        )
    }
}
