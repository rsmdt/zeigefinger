import AVFoundation
import CoreGraphics
import Observation

enum Permissions {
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
        CGRequestScreenCaptureAccess()
    }
}

@MainActor
@Observable
final class SystemStatus {
    var cameras: [AVCaptureDevice] = []
    var camera = Permissions.camera
    var hasScreenRecording = Permissions.hasScreenRecording
    var shortcutRevision = 0

    func refresh() {
        cameras = CameraSession.availableCameras()
        camera = Permissions.camera
        hasScreenRecording = Permissions.hasScreenRecording
    }
}
