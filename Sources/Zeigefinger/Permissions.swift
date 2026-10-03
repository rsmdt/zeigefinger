import AppKit
import AVFoundation
import CoreGraphics
import Observation
import ZeigefingerCore

@MainActor
enum Permissions {
    private static let screenRecordingRequestedKey = "screenRecordingRequested"
    private static var screenRecordingRequestedThisLaunch = false

    static var camera: AVAuthorizationStatus {
        AVCaptureDevice.authorizationStatus(for: .video)
    }

    static func requestCamera() async -> Bool {
        await AVCaptureDevice.requestAccess(for: .video)
    }

    static var hasScreenRecording: Bool {
        CGPreflightScreenCaptureAccess()
    }

    static func requestScreenRecording() {
        UserDefaults.standard.set(true, forKey: screenRecordingRequestedKey)
        screenRecordingRequestedThisLaunch = true
        CGRequestScreenCaptureAccess()
    }

    static var cameraState: PermissionState {
        PermissionState.camera(isAuthorized: camera == .authorized, isUndetermined: camera == .notDetermined)
    }

    static var screenRecordingState: PermissionState {
        PermissionState.screenRecording(
            isGranted: hasScreenRecording,
            wasRequested: UserDefaults.standard.bool(forKey: screenRecordingRequestedKey),
            wasRequestedThisLaunch: screenRecordingRequestedThisLaunch
        )
    }

    static let cameraSettingsURL = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera"
    )!

    static let screenRecordingSettingsURL = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"
    )!

    static func relaunch() {
        let relauncher = Process()
        relauncher.executableURL = URL(fileURLWithPath: "/bin/sh")
        relauncher.arguments = ["-c", "sleep 0.5; /usr/bin/open \"$0\"", Bundle.main.bundlePath]
        try? relauncher.run()
        NSApp.terminate(nil)
    }
}

@MainActor
@Observable
final class SystemStatus {
    var cameras: [AVCaptureDevice] = []
    var camera = Permissions.cameraState
    var screenRecording = Permissions.screenRecordingState
    var shortcutRevision = 0
    var startsAtLogin = LoginItem.isEnabled
    var zoomProblem: String?
    var webcamProblem: String?

    func refresh() {
        cameras = CameraSession.availableCameras()
        camera = Permissions.cameraState
        screenRecording = Permissions.screenRecordingState
        startsAtLogin = LoginItem.isEnabled
    }

    func setStartsAtLogin(_ enabled: Bool) {
        LoginItem.setEnabled(enabled)
        startsAtLogin = LoginItem.isEnabled
    }
}
