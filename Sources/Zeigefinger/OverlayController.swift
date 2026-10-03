import AppKit
import ZeigefingerCore

@MainActor
final class OverlayController {
    private let store: SettingsStore
    private let status: SystemStatus
    private let pointerTracker = PointerTracker()
    private let zoomEngine = ZoomEngine()
    private var panels: [(panel: OverlayPanel, view: OverlayView)] = []
    private var screens: [NSScreen] = []
    private var screenObserver: NSObjectProtocol?
    private var clickMonitor: ClickMonitor?
    private var appliedPointerOptions: PointerTracker.Options?

    init(store: SettingsStore, status: SystemStatus) {
        self.store = store
        self.status = status
        rebuildPanels()
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.rebuildPanels() }
        }
        observeSettings()
        clickMonitor = ClickMonitor { [weak self] location, button in
            self?.playRipple(at: location, button: button)
        }
    }

    private func playRipple(at location: CGPoint, button: MouseButton) {
        let settings = store.settings
        guard settings.rippleEnabled,
              let index = DisplayCoordinates.indexOfScreen(containing: location, frames: screens.map(\.frame))
        else { return }
        ClickRipple.play(
            in: panels[index].view.rippleHostLayer,
            at: DisplayCoordinates.localPoint(location, in: screens[index].frame),
            color: settings.ripple.color(for: button),
            settings: settings.ripple
        )
    }

    private func observeSettings() {
        withObservationTracking {
            applySettings(store.settings)
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeSettings() }
        }
    }

    private func applySettings(_ settings: AppSettings) {
        let spotlightGeometry = SpotlightGeometry(settings: settings.spotlight, coveringScreens: screens.map(\.frame))
        for entry in panels {
            entry.view.apply(settings, spotlightGeometry: spotlightGeometry)
        }
        updateZoom(enabled: settings.zoomEnabled)
        let pointerOptions = PointerTracker.Options(
            showsHighlight: settings.highlightEnabled,
            showsSpotlight: settings.spotlightEnabled,
            zoomLevel: settings.zoomEnabled ? settings.zoom.level : nil,
            hiding: settings.hiding
        )
        guard pointerOptions != appliedPointerOptions else { return }
        appliedPointerOptions = pointerOptions
        pointerTracker.update(pointerOptions)
    }

    private func updateZoom(enabled: Bool, restart: Bool = false) {
        guard enabled else {
            if zoomEngine.isRunning { zoomEngine.stop() }
            return
        }
        guard Permissions.hasScreenRecording else {
            Permissions.requestScreenRecording()
            status.refresh()
            zoomFailed(
                status.screenRecording == .relaunchNeeded
                    ? "\(Feature.zoom.title) needs Screen Recording. Allow Zeigefinger in System Settings, then relaunch."
                    : "\(Feature.zoom.title) needs Screen Recording. Allow Zeigefinger in System Settings."
            )
            return
        }
        guard restart || !zoomEngine.isRunning else { return }
        status.zoomProblem = nil
        zoomEngine.start(screens: screens, layers: panels.map(\.view.zoomLayer)) { [weak self] error in
            self?.zoomFailed("\(Feature.zoom.title) stopped: \(error.localizedDescription)")
        }
    }

    private func zoomFailed(_ problem: String) {
        status.zoomProblem = problem
        store.settings.zoomEnabled = false
    }


    private func rebuildPanels() {
        for entry in panels {
            entry.panel.close()
        }
        screens = NSScreen.screens
        panels = screens.map { screen in
            let panel = OverlayPanel(screen: screen)
            let view = OverlayView(frame: CGRect(origin: .zero, size: screen.frame.size))
            panel.contentView = view
            panel.orderFrontRegardless()
            return (panel, view)
        }
        pointerTracker.setTargets(
            zip(screens, panels).map { screen, entry in
                PointerTracker.Target(
                    screenFrame: screen.frame,
                    highlightLayer: entry.view.highlightLayer,
                    spotlightLayer: entry.view.spotlightLayer,
                    zoomLayer: entry.view.zoomLayer,
                    fadingLayer: entry.view.highlightFadeLayer
                )
            },
            screens: screens
        )
        applySettings(store.settings)
        updateZoom(enabled: store.settings.zoomEnabled, restart: true)
    }
}
