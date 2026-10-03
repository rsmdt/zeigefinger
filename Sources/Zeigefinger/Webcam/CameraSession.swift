import AVFoundation

final class CameraSession: @unchecked Sendable {
    let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "com.r16t.zeigefinger.camera")
    private var input: AVCaptureDeviceInput?

    static func availableCameras() -> [AVCaptureDevice] {
        AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera, .external, .continuityCamera],
            mediaType: .video,
            position: .unspecified
        ).devices
    }

    func start(cameraID: String?) {
        queue.async { [self] in
            let device =
                cameraID.flatMap(AVCaptureDevice.init(uniqueID:))
                ?? AVCaptureDevice.systemPreferredCamera
                ?? Self.availableCameras().first
            if input?.device != device {
                session.beginConfiguration()
                if let input { session.removeInput(input) }
                input = device.flatMap { try? AVCaptureDeviceInput(device: $0) }
                if let input, session.canAddInput(input) { session.addInput(input) }
                if session.canSetSessionPreset(.hd1280x720) { session.sessionPreset = .hd1280x720 }
                session.commitConfiguration()
            }
            if !session.isRunning { session.startRunning() }
        }
    }

    func stop() {
        queue.async { [self] in
            session.stopRunning()
        }
    }
}
