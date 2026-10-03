import AppKit
import ZeigefingerCore

@MainActor
final class WebcamController {
    private let store: SettingsStore
    private let status: SystemStatus
    private let camera = CameraSession()
    private let panel = WebcamBubblePanel()
    private let bubbleView: WebcamBubbleView
    private var appliedWebcam: WebcamSettings?
    private var isShowing = false
    private var screenObserver: NSObjectProtocol?

    init(store: SettingsStore, status: SystemStatus) {
        self.store = store
        self.status = status
        bubbleView = WebcamBubbleView(session: camera.session)
        panel.contentView = bubbleView
        bubbleView.onDragEnded = { [weak self] origin in self?.dragEnded(at: origin) }
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.positionPanel() }
        }
        observeSettings()
    }

    private func observeSettings() {
        withObservationTracking {
            apply(enabled: store.settings.webcamEnabled, webcam: store.settings.webcam)
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeSettings() }
        }
    }

    private func apply(enabled: Bool, webcam: WebcamSettings) {
        guard enabled else {
            hide()
            return
        }
        switch Permissions.camera {
        case .authorized:
            show(webcam)
        case .notDetermined:
            Task {
                let granted = await Permissions.requestCamera()
                status.refresh()
                guard store.settings.webcamEnabled else { return }
                if granted {
                    show(store.settings.webcam)
                } else {
                    cameraDenied()
                }
            }
        default:
            cameraDenied()
        }
    }

    private func cameraDenied() {
        status.refresh()
        status.webcamProblem = "\(Feature.webcam.title) needs Camera access. Allow Zeigefinger in System Settings."
        store.settings.webcamEnabled = false
    }

    private func show(_ webcam: WebcamSettings) {
        status.webcamProblem = nil
        if appliedWebcam?.cameraID != webcam.cameraID || !isShowing {
            camera.start(cameraID: webcam.cameraID)
        }
        if appliedWebcam != webcam || !isShowing {
            appliedWebcam = webcam
            bubbleView.apply(webcam)
            positionPanel()
        }
        if !isShowing {
            isShowing = true
            panel.orderFrontRegardless()
            bubbleView.refreshLayout()
        }
    }

    private func hide() {
        guard isShowing else { return }
        isShowing = false
        panel.orderOut(nil)
        camera.stop()
    }

    private func positionPanel() {
        let webcam = store.settings.webcam
        let screens = NSScreen.screens
        guard let mainScreen = screens.first else { return }
        let placement = webcam.placement.resolved(
            availableDisplayIDs: screens.map(\.displayID),
            mainDisplayID: mainScreen.displayID
        )
        let screen = screens.first { $0.displayID == placement.displayID } ?? mainScreen
        let size = CGSize(width: webcam.size, height: webcam.size)
        let origin = BubbleLayout.origin(for: placement, size: size, in: screen.visibleFrame)
        panel.setFrame(CGRect(origin: origin, size: size), display: true)
        bubbleView.refreshLayout()
    }

    private func dragEnded(at origin: CGPoint) {
        let size = panel.frame.size
        let center = CGPoint(x: origin.x + size.width / 2, y: origin.y + size.height / 2)
        let screens = NSScreen.screens
        guard let index = DisplayCoordinates.indexOfScreen(containing: center, frames: screens.map(\.frame))
            ?? screens.indices.first
        else { return }
        let screen = screens[index]
        let snapped = BubbleLayout.snappedOrigin(origin, size: size, in: screen.visibleFrame)
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.2
            panel.animator().setFrame(CGRect(origin: snapped, size: size), display: true)
        }
        store.settings.webcam.placement = BubbleLayout.placement(
            forOrigin: snapped,
            size: size,
            in: screen.visibleFrame,
            displayID: screen.displayID
        )
    }
}

extension NSScreen {
    var displayID: UInt32 {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }
}
