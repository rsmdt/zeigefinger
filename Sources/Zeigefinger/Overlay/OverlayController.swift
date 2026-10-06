import AppKit
import ZeigefingerCore

@MainActor
final class OverlayController {
    private let store: SettingsStore
    private let status: SystemStatus
    private let assistant: AssistantController
    private let pointerTracker = PointerTracker()
    private let zoomEngine = ZoomEngine()
    private let lensFollower = LensFollower()
    private var overlays: [(screen: NSScreen, panel: OverlayPanel, view: OverlayView)] = []
    private var clickMonitor: ClickMonitor?
    private var appliedPointerOptions: PointerTracker.Options?
    private var settingsObservation: Task<Void, Never>?
    private var assistantObservation: Task<Void, Never>?
    private var pointerObservation: Task<Void, Never>?

    init(store: SettingsStore, status: SystemStatus, assistant: AssistantController) {
        self.store = store
        self.status = status
        self.assistant = assistant
        rebuildPanels()
        observeSettings()
        observeAssistant()
        clickMonitor = ClickMonitor { [weak self] location, button in
            self?.playRipple(at: location, button: button)
        }
    }

    func screensChanged() {
        rebuildPanels()
    }

    private func playRipple(at location: CGPoint, button: MouseButton) {
        let settings = store.settings
        guard settings.rippleEnabled,
            let index = DisplayCoordinates.indexOfScreen(containing: location, frames: overlays.map(\.screen.frame))
        else { return }
        ClickRipple.play(
            in: overlays[index].view.rippleHostLayer,
            at: DisplayCoordinates.localPoint(location, in: overlays[index].screen.frame),
            color: settings.ripple.color(for: button),
            settings: settings.ripple
        )
    }

    private func observeSettings() {
        let store = store
        settingsObservation = Task { [weak self] in
            for await settings in Observations({ store.settings }) {
                self?.applySettings(settings)
            }
        }
    }

    private func observeAssistant() {
        let assistant = assistant
        assistantObservation = Task { [weak self] in
            for await isWorking in Observations({ assistant.isWorking }) {
                self?.showAssistantGlow(isWorking)
            }
        }
        pointerObservation = Task { [weak self] in
            for await pointer in Observations({ assistant.pointer }) {
                self?.showAssistantPointer(pointer)
            }
        }
    }

    private func showAssistantPointer(_ pointer: AssistantPointer?) {
        let primaryHeight = overlays.first?.screen.frame.height ?? 0
        for entry in overlays {
            let display = DisplayCoordinates.topLeftFrame(entry.screen.frame, primaryHeight: primaryHeight)
            let isOnThisDisplay = pointer.map { display.contains($0.tip) } ?? false
            entry.view.assistantPointerLayer.show(isOnThisDisplay ? pointer : nil, display: display)
        }
    }

    private func showAssistantGlow(_ isVisible: Bool) {
        for entry in overlays {
            entry.view.assistantGlowLayer.setVisible(isVisible)
        }
    }

    private func applySettings(_ settings: AppSettings) {
        let spotlightGeometry = SpotlightGeometry(
            settings: settings.spotlight, coveringScreens: overlays.map(\.screen.frame))
        for entry in overlays {
            entry.view.apply(settings, spotlightGeometry: spotlightGeometry)
        }
        updateZoom(enabled: settings.zoomEnabled)
        lensFollower.update(settings.zoomEnabled && settings.zoom.mode == .lens ? settings.zoom : nil)
        let pointerOptions = PointerTracker.Options(
            showsHighlight: settings.highlightEnabled,
            showsSpotlight: settings.spotlightEnabled,
            zoomLevel: settings.zoomEnabled && settings.zoom.mode == .fullScreen ? settings.zoom.level : nil,
            hiding: settings.hiding
        )
        guard pointerOptions != appliedPointerOptions else { return }
        appliedPointerOptions = pointerOptions
        pointerTracker.update(pointerOptions)
    }

    private func updateZoom(enabled: Bool, restart: Bool = false) {
        guard enabled else {
            zoomEngine.stop()
            return
        }
        guard status.checkScreenRecording() == .allowed else {
            let state = status.requestScreenRecording()
            zoomFailed(
                state == .relaunchNeeded
                    ? "\(Feature.zoom.title) needs Screen Recording. Allow \(AppInfo.name) in System Settings, then relaunch."
                    : "\(Feature.zoom.title) needs Screen Recording. Allow \(AppInfo.name) in System Settings."
            )
            return
        }
        guard restart || !zoomEngine.isRunning else { return }
        status.problems[.zoom] = nil
        zoomEngine.start(
            screens: overlays.map(\.screen),
            layers: overlays.map { [$0.view.zoomLayer] + $0.view.lensView.contentLayers }
        ) { [weak self] error in
            self?.zoomFailed("\(Feature.zoom.title) stopped: \(error.localizedDescription)")
        }
    }

    private func zoomFailed(_ problem: String) {
        status.problems[.zoom] = problem
        store.settings.zoomEnabled = false
    }

    private func rebuildPanels() {
        for entry in overlays {
            entry.panel.close()
        }
        overlays = NSScreen.screens.map { screen in
            let panel = OverlayPanel(screen: screen)
            let view = OverlayView(frame: CGRect(origin: .zero, size: screen.frame.size))
            panel.contentView = view
            panel.orderFrontRegardless()
            return (screen, panel, view)
        }
        lensFollower.setTargets(overlays.map { LensFollower.Target(screen: $0.screen, lensView: $0.view.lensView) })
        pointerTracker.setTargets(
            overlays.map { entry in
                PointerTracker.Target(
                    screenFrame: entry.screen.frame,
                    highlightLayer: entry.view.highlightLayer,
                    spotlightLayer: entry.view.spotlightLayer,
                    zoomLayer: entry.view.zoomLayer,
                    fadingLayer: entry.view.highlightFadeLayer
                )
            },
            screens: overlays.map(\.screen)
        )
        applySettings(store.settings)
        showAssistantGlow(assistant.isWorking)
        showAssistantPointer(assistant.pointer)
        updateZoom(enabled: store.settings.zoomEnabled, restart: true)
    }
}
