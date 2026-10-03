import AppKit
import CoreMedia
import ScreenCaptureKit

final class ZoomStream: NSObject, SCStreamOutput, SCStreamDelegate, @unchecked Sendable {
    private let layer: CALayer
    private let onStop: @MainActor (any Error) -> Void
    private let queue = DispatchQueue(label: "com.r16t.zeigefinger.zoom")
    private var stream: SCStream?

    init(layer: CALayer, onStop: @escaping @MainActor (any Error) -> Void) {
        self.layer = layer
        self.onStop = onStop
    }

    @MainActor func start(display: SCDisplay, excluding applications: [SCRunningApplication], scale: CGFloat)
        async throws
    {
        let filter = SCContentFilter(display: display, excludingApplications: applications, exceptingWindows: [])
        let configuration = SCStreamConfiguration()
        configuration.width = Int(CGFloat(display.width) * scale)
        configuration.height = Int(CGFloat(display.height) * scale)
        configuration.pixelFormat = kCVPixelFormatType_32BGRA
        configuration.showsCursor = false
        configuration.minimumFrameInterval = CMTime(value: 1, timescale: 60)
        configuration.queueDepth = 4
        let stream = SCStream(filter: filter, configuration: configuration, delegate: self)
        try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: queue)
        self.stream = stream
        try await stream.startCapture()
    }

    @MainActor func stop() async {
        try? await stream?.stopCapture()
        stream = nil
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.contents = nil
        CATransaction.commit()
    }

    func stream(_ stream: SCStream, didStopWithError error: any Error) {
        Task { @MainActor in onStop(error) }
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .screen,
            let attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: false)
                as? [[SCStreamFrameInfo: Any]],
            let statusValue = attachments.first?[.status] as? Int,
            SCFrameStatus(rawValue: statusValue) == .complete,
            let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer),
            let surface = CVPixelBufferGetIOSurface(pixelBuffer)?.takeUnretainedValue()
        else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.contents = surface
        CATransaction.commit()
    }
}

@MainActor
final class ZoomEngine {
    private var streams: [ZoomStream] = []
    private var startTask: Task<Void, Never>?
    private(set) var isRunning = false

    func start(screens: [NSScreen], layers: [CALayer], onFailure: @escaping @MainActor (any Error) -> Void) {
        stop()
        isRunning = true
        let ownBundleID = Bundle.main.bundleIdentifier
        let targets = zip(screens, layers).map { (displayID: $0.displayID, scale: $0.backingScaleFactor, layer: $1) }
        startTask = Task { [weak self] in
            var started: [ZoomStream] = []
            do {
                let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
                let ownApps = content.applications.filter { $0.bundleIdentifier == ownBundleID }
                for target in targets {
                    try Task.checkCancellation()
                    guard let display = content.displays.first(where: { $0.displayID == target.displayID }) else {
                        continue
                    }
                    let stream = ZoomStream(layer: target.layer) { [weak self] error in
                        self?.stop()
                        onFailure(error)
                    }
                    try await stream.start(display: display, excluding: ownApps, scale: target.scale)
                    started.append(stream)
                }
                guard let self, !Task.isCancelled else {
                    for stream in started { await stream.stop() }
                    return
                }
                streams = started
            } catch {
                for stream in started { await stream.stop() }
                guard !Task.isCancelled else { return }
                self?.isRunning = false
                onFailure(error)
            }
        }
    }

    func stop() {
        guard startTask != nil || !streams.isEmpty else { return }
        startTask?.cancel()
        startTask = nil
        isRunning = false
        let stopping = streams
        streams = []
        Task {
            for stream in stopping { await stream.stop() }
        }
    }
}
