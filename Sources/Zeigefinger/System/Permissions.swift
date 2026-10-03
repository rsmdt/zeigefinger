import AppKit
import AVFoundation
import CoreGraphics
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
        do {
            try relauncher.run()
        } catch {
            return
        }
        NSApp.terminate(nil)
    }
}

enum Permission {
    case camera
    case screenRecording

    @MainActor
    var settingsURL: URL {
        switch self {
        case .camera: Permissions.cameraSettingsURL
        case .screenRecording: Permissions.screenRecordingSettingsURL
        }
    }
}

extension Feature {
    var requiredPermission: Permission? {
        switch self {
        case .webcam: .camera
        case .zoom: .screenRecording
        case .highlight, .ripple, .spotlight: nil
        }
    }
}
