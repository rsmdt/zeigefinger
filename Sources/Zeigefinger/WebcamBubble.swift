import AppKit
import AVFoundation
import ZeigefingerCore

final class WebcamBubblePanel: NSPanel {
    init() {
        super.init(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = NSWindow.Level(rawValue: NSWindow.Level.screenSaver.rawValue + 1)
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        isMovable = false
        becomesKeyOnlyIfNeeded = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

private final class VideoPreviewView: NSView {
    private let mirrorLayer = CALayer()
    private let previewLayer: AVCaptureVideoPreviewLayer
    private var sessionObserver: NSObjectProtocol?

    init(session: AVCaptureSession) {
        previewLayer = AVCaptureVideoPreviewLayer(session: session)
        super.init(frame: .zero)
        wantsLayer = true
        layer?.masksToBounds = true
        layer?.cornerCurve = .continuous
        layer?.backgroundColor = NSColor.black.cgColor
        previewLayer.videoGravity = .resizeAspectFill
        mirrorLayer.addSublayer(previewLayer)
        layer?.addSublayer(mirrorLayer)
        sessionObserver = NotificationCenter.default.addObserver(
            forName: AVCaptureSession.didStartRunningNotification,
            object: session,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.refreshPreviewGeometry() }
        }
    }

    var isMirrored = false {
        didSet {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            mirrorLayer.sublayerTransform = isMirrored ? CATransform3DMakeScale(-1, 1, 1) : CATransform3DIdentity
            CATransaction.commit()
        }
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        refreshPreviewGeometry()
    }

    func refreshPreviewGeometry() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let scale = window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 2
        mirrorLayer.contentsScale = scale
        previewLayer.contentsScale = scale
        mirrorLayer.frame = bounds
        previewLayer.frame = mirrorLayer.bounds
        previewLayer.setNeedsLayout()
        previewLayer.layoutIfNeeded()
        CATransaction.commit()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        refreshPreviewGeometry()
    }
}

private final class InsetContentView: NSView {
    private let inset: CGFloat

    init(inset: CGFloat) {
        self.inset = inset
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func resizeSubviews(withOldSize oldSize: NSSize) {
        for subview in subviews {
            subview.frame = bounds.insetBy(dx: inset, dy: inset)
        }
    }
}

final class WebcamBubbleView: NSView {
    private static let rimWidth: CGFloat = 6

    private let glass = NSGlassEffectView()
    private let glassContent = InsetContentView(inset: WebcamBubbleView.rimWidth)
    private let videoView: VideoPreviewView
    private var dragOffset: CGPoint?
    var onDragEnded: ((CGPoint) -> Void)?

    init(session: AVCaptureSession) {
        videoView = VideoPreviewView(session: session)
        super.init(frame: .zero)
        glassContent.addSubview(videoView)
        glass.style = .clear
        glass.contentView = glassContent
        addSubview(glass)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    func apply(_ webcam: WebcamSettings) {
        glass.cornerRadius = webcam.cornerRadius
        videoView.layer?.cornerRadius = max(0, webcam.cornerRadius - Self.rimWidth)
        videoView.isMirrored = webcam.isMirrored
        needsLayout = true
    }

    func refreshLayout() {
        layoutSubtreeIfNeeded()
        videoView.refreshPreviewGeometry()
    }

    override func layout() {
        super.layout()
        glass.frame = bounds
        glassContent.frame = glass.bounds
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func hitTest(_ point: NSPoint) -> NSView? {
        frame.contains(point) ? self : nil
    }

    override func mouseDown(with event: NSEvent) {
        dragOffset = event.locationInWindow
    }

    override func mouseDragged(with event: NSEvent) {
        guard let dragOffset, let window else { return }
        let mouse = NSEvent.mouseLocation
        window.setFrameOrigin(CGPoint(x: mouse.x - dragOffset.x, y: mouse.y - dragOffset.y))
    }

    override func mouseUp(with event: NSEvent) {
        guard dragOffset != nil, let window else { return }
        dragOffset = nil
        onDragEnded?(window.frame.origin)
    }
}
