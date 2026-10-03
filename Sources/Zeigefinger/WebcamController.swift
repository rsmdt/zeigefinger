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
        let size = CGSize(width: webcam.size, height: webcam.size)
        guard let frame = BubbleLayout.frame(for: webcam.placement, size: size, displays: Self.displays) else { return }
        panel.setFrame(frame, display: true)
        bubbleView.refreshLayout()
    }

    private static var displays: [BubbleDisplay] {
        NSScreen.screens.map { BubbleDisplay(id: $0.displayID, frame: $0.frame, visibleFrame: $0.visibleFrame) }
    }

    private func dragEnded(at origin: CGPoint) {
        let size = panel.frame.size
        guard let drop = BubbleLayout.drop(origin: origin, size: size, displays: Self.displays) else { return }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.2
            panel.animator().setFrame(CGRect(origin: drop.origin, size: size), display: true)
        }
        store.settings.webcam.placement = drop.placement
    }
}

extension NSScreen {
    var displayID: UInt32 {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }
}
