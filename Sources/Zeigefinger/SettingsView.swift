import AppKit
import AVFoundation
import KeyboardShortcuts
import SwiftUI
import ZeigefingerCore

struct SettingsView: View {
    @Bindable var store: SettingsStore
    let status: SystemStatus

    var body: some View {
        Form {
            Section("Cursor highlight") {
                Toggle("Show highlight", isOn: $store.settings.highlightEnabled)
                Picker("Shape", selection: $store.settings.highlight.shape) {
                    ForEach(HighlightShape.allCases, id: \.self) { shape in
                        Text(shape.rawValue.capitalized).tag(shape)
                    }
                }
                ColorPicker("Color", selection: colorBinding(\.highlight.color), supportsOpacity: false)
                LabeledContent("Size") {
                    Slider(value: $store.settings.highlight.size, in: HighlightSettings.sizeRange)
                }
                LabeledContent("Opacity") {
                    Slider(value: $store.settings.highlight.opacity, in: HighlightSettings.opacityRange)
                }
            }
            Section("Click ripple") {
                Toggle("Show ripple on click", isOn: $store.settings.rippleEnabled)
                ColorPicker("Left click", selection: colorBinding(\.ripple.leftColor), supportsOpacity: false)
                ColorPicker("Right click", selection: colorBinding(\.ripple.rightColor), supportsOpacity: false)
            }
            Section("Spotlight") {
                Toggle("Dim around the cursor", isOn: $store.settings.spotlightEnabled)
                LabeledContent("Radius") {
                    Slider(value: $store.settings.spotlight.radius, in: SpotlightSettings.radiusRange)
                }
                LabeledContent("Dim strength") {
                    Slider(value: $store.settings.spotlight.dim, in: SpotlightSettings.dimRange)
                }
                LabeledContent("Edge softness") {
                    Slider(value: $store.settings.spotlight.softness, in: SpotlightSettings.softnessRange)
                }
            }
            Section("Zoom") {
                Toggle("Magnify around the cursor", isOn: $store.settings.zoomEnabled)
                LabeledContent("Level") {
                    HStack {
                        Slider(value: $store.settings.zoom.level, in: ZoomSettings.levelRange, step: 0.25)
                        Text(store.settings.zoom.level.formatted(.number.precision(.fractionLength(2))) + "×")
                            .monospacedDigit()
                    }
                }
            }
            Section("Webcam bubble") {
                Toggle("Show webcam bubble", isOn: $store.settings.webcamEnabled)
                Picker("Camera", selection: $store.settings.webcam.cameraID) {
                    Text("System default").tag(String?.none)
                    ForEach(status.cameras, id: \.uniqueID) { camera in
                        Text(camera.localizedName).tag(Optional(camera.uniqueID))
                    }
                }
                Picker("Shape", selection: $store.settings.webcam.shape) {
                    Text("Circle").tag(BubbleShape.circle)
                    Text("Rounded rectangle").tag(BubbleShape.roundedRectangle)
                }
                Picker("Size", selection: $store.settings.webcam.size) {
                    Text("S").tag(BubbleSize.small)
                    Text("M").tag(BubbleSize.medium)
                    Text("L").tag(BubbleSize.large)
                }
                .pickerStyle(.segmented)
                Toggle("Mirror", isOn: $store.settings.webcam.isMirrored)
            }
            Section("Shortcuts") {
                ForEach(Hotkeys.toggles, id: \.name.rawValue) { toggle in
                    KeyboardShortcuts.Recorder(toggle.title, name: toggle.name)
                }
            }
            Section("Permissions") {
                LabeledContent("Camera", value: cameraStatusText)
                LabeledContent("Screen Recording", value: status.hasScreenRecording ? "Granted" : "Not granted")
                Button("Open Privacy & Security Settings…") {
                    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy")!)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
        .background(CaptureExclusion())
        .onAppear {
            NSApp.activate()
            status.refresh()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            status.refresh()
        }
    }

    private var cameraStatusText: String {
        switch status.camera {
        case .authorized: "Granted"
        case .denied: "Denied"
        case .restricted: "Restricted"
        case .notDetermined: "Asked when the webcam is turned on"
        @unknown default: "Unknown"
        }
    }

    private func colorBinding(_ keyPath: WritableKeyPath<AppSettings, RGBAColor>) -> Binding<Color> {
        Binding(
            get: { Color(nsColor: NSColor(store.settings[keyPath: keyPath])) },
            set: { store.settings[keyPath: keyPath] = NSColor($0).rgbaColor }
        )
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
