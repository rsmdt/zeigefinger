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
    private var settingsObservation: Task<Void, Never>?
    private var cameraRequest: Task<Void, Never>?

    init(store: SettingsStore, status: SystemStatus) {
        self.store = store
        self.status = status
        bubbleView = WebcamBubbleView(session: camera.session)
        panel.contentView = bubbleView
        bubbleView.onDragEnded = { [weak self] origin in self?.dragEnded(at: origin) }
        observeSettings()
    }

    func screensChanged() {
        positionPanel()
    }

    private func observeSettings() {
        let store = store
        settingsObservation = Task { [weak self] in
            for await settings in Observations({ store.settings }) {
                self?.apply(enabled: settings.webcamEnabled, webcam: settings.webcam)
            }
        }
    }

    private func apply(enabled: Bool, webcam: WebcamSettings) {
        guard enabled else {
            hide()
            return
        }
        switch status.checkCamera() {
        case .allowed:
            show(webcam)
        case .notAsked:
            guard cameraRequest == nil else { return }
            cameraRequest = Task {
                defer { cameraRequest = nil }
                let state = await status.requestCamera()
                guard store.settings.webcamEnabled else { return }
                if state == .allowed {
                    show(store.settings.webcam)
                } else {
                    cameraDenied()
                }
            }
        case .denied, .relaunchNeeded:
            cameraDenied()
        }
    }

    private func cameraFailed(_ error: any Error) {
        status.problems[.webcam] = "\(Feature.webcam.title) can't use the camera: \(error.localizedDescription)"
        store.settings.webcamEnabled = false
    }

    private func cameraDenied() {
        status.problems[.webcam] =
            "\(Feature.webcam.title) needs Camera access. Allow \(AppInfo.name) in System Settings."
        store.settings.webcamEnabled = false
    }

    private func show(_ webcam: WebcamSettings) {
        if status.problems[.webcam] != nil {
            status.problems[.webcam] = nil
        }
        if appliedWebcam?.cameraID != webcam.cameraID || !isShowing {
            camera.start(cameraID: webcam.cameraID) { [weak self] error in
                Task { @MainActor in self?.cameraFailed(error) }
            }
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
