import AVFoundation
import Foundation

enum CameraSessionError: LocalizedError {
    case noCamera

    var errorDescription: String? {
        switch self {
        case .noCamera: "No camera is available."
        }
    }
}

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

    func start(cameraID: String?, onFailure: @escaping @Sendable (any Error) -> Void) {
        queue.async { [self] in
            let device =
                cameraID.flatMap(AVCaptureDevice.init(uniqueID:))
                ?? AVCaptureDevice.systemPreferredCamera
                ?? Self.availableCameras().first
            guard let device else {
                onFailure(CameraSessionError.noCamera)
                return
            }
            if input?.device != device {
                do {
                    try switchInput(to: device)
                } catch {
                    onFailure(error)
                    return
                }
            }
            if !session.isRunning { session.startRunning() }
        }
    }

    private func switchInput(to device: AVCaptureDevice) throws {
        let newInput = try AVCaptureDeviceInput(device: device)
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        if let input { session.removeInput(input) }
        input = nil
        if session.canAddInput(newInput) {
            session.addInput(newInput)
            input = newInput
        }
        if session.canSetSessionPreset(.hd1280x720) { session.sessionPreset = .hd1280x720 }
    }

    func stop() {
        queue.async { [self] in
            session.stopRunning()
        }
    }
}
