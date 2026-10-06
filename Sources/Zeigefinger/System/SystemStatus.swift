import AVFoundation
import Observation
import ZeigefingerCore

@MainActor
@Observable
final class SystemStatus {
    var cameras: [AVCaptureDevice] = []
    var camera = Permissions.cameraState
    var screenRecording = Permissions.screenRecordingState
    var accessibility = Permissions.accessibilityState
    private(set) var isLoginItemEnabled = LoginItem.isEnabled
    var problems: [Feature: String] = [:]

    func refresh() {
        cameras = CameraSession.availableCameras()
        camera = Permissions.cameraState
        screenRecording = Permissions.screenRecordingState
        accessibility = Permissions.accessibilityState
        isLoginItemEnabled = LoginItem.isEnabled
    }

    var startsAtLogin: Bool {
        get { isLoginItemEnabled }
        set {
            LoginItem.setEnabled(newValue)
            isLoginItemEnabled = LoginItem.isEnabled
        }
    }

    func state(of permission: Permission) -> PermissionState {
        switch permission {
        case .camera: camera
        case .screenRecording: screenRecording
        case .accessibility: accessibility
        }
    }

    func checkCamera() -> PermissionState {
        camera = Permissions.cameraState
        return camera
    }

    func requestCamera() async -> PermissionState {
        _ = await Permissions.requestCamera()
        return checkCamera()
    }

    func checkScreenRecording() -> PermissionState {
        screenRecording = Permissions.screenRecordingState
        return screenRecording
    }

    func requestScreenRecording() -> PermissionState {
        Permissions.requestScreenRecording()
        return checkScreenRecording()
    }

    func requestAccessibility() {
        Permissions.requestAccessibility()
        accessibility = Permissions.accessibilityState
    }

}
