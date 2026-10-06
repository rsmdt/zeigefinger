import AppKit
import ApplicationServices
import AVFoundation
import CoreGraphics
import ZeigefingerCore

@MainActor
enum Permissions {
    private static let screenRecordingRequestedKey = "screenRecordingRequested"
    private static let accessibilityRequestedKey = "accessibilityRequested"
    private static let accessibilityPromptOption = "AXTrustedCheckOptionPrompt"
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

    static var hasAccessibility: Bool {
        AXIsProcessTrusted()
    }

    static func requestAccessibility() {
        UserDefaults.standard.set(true, forKey: accessibilityRequestedKey)
        _ = AXIsProcessTrustedWithOptions([accessibilityPromptOption: true] as CFDictionary)
    }

    static var accessibilityState: PermissionState {
        PermissionState.accessibility(
            isTrusted: hasAccessibility, wasRequested: UserDefaults.standard.bool(forKey: accessibilityRequestedKey))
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

    static let accessibilitySettingsURL = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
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
    case accessibility

    @MainActor
    var settingsURL: URL {
        switch self {
        case .camera: Permissions.cameraSettingsURL
        case .screenRecording: Permissions.screenRecordingSettingsURL
        case .accessibility: Permissions.accessibilitySettingsURL
        }
    }

    var title: String {
        switch self {
        case .camera: "Camera"
        case .screenRecording: "Screen Recording"
        case .accessibility: "Accessibility"
        }
    }

    var usedBy: String {
        switch self {
        case .camera: Feature.webcam.title
        case .screenRecording: "\(Feature.zoom.title) and assistant mode"
        case .accessibility: "assistant mode"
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
