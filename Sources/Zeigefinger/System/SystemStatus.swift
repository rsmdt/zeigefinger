import AVFoundation
import Observation
import ZeigefingerCore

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

    func setStartsAtLogin(_ enabled: Bool) {
        LoginItem.setEnabled(enabled)
        startsAtLogin = LoginItem.isEnabled
    }
}
