import AppKit
import CoreMedia
import ScreenCaptureKit

final class ZoomStream: NSObject, SCStreamOutput, SCStreamDelegate, @unchecked Sendable {
    private let layers: [CALayer]
    private let onStop: @MainActor (any Error) -> Void
    private let queue = DispatchQueue(label: "com.r16t.zeigefinger.zoom")
    private var stream: SCStream?

    init(layers: [CALayer], onStop: @escaping @MainActor (any Error) -> Void) {
        self.layers = layers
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
        do {
            try await stream.startCapture()
        } catch {
            try? stream.removeStreamOutput(self, type: .screen)
            throw error
        }
        self.stream = stream
    }

    @MainActor func stop() async {
        try? await stream?.stopCapture()
        stream = nil
        CATransaction.withoutActions {
            for layer in layers {
                layer.contents = nil
            }
        }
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
        CATransaction.withoutActions {
            for layer in layers {
                layer.contents = surface
            }
        }
    }
}

@MainActor
final class ZoomEngine {
    private var streams: [ZoomStream] = []
    private var startTask: Task<Void, Never>?
    private var generation = 0
    private(set) var isRunning = false

    func start(screens: [NSScreen], layers: [[CALayer]], onFailure: @escaping @MainActor (any Error) -> Void) {
        stop()
        generation += 1
        let currentGeneration = generation
        isRunning = true
        let ownBundleID = Bundle.main.bundleIdentifier
        let targets = zip(screens, layers).map { (displayID: $0.displayID, scale: $0.backingScaleFactor, layers: $1) }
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
                    let stream = ZoomStream(layers: target.layers) { [weak self] error in
                        guard let self, generation == currentGeneration else { return }
                        stop()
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
        generation += 1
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
