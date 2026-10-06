import AppKit
import QuartzCore
import ZeigefingerCore

final class OverlayView: NSView {
    let zoomLayer = CALayer()
    let highlightFadeLayer = CALayer()
    let spotlightLayer = SpotlightLayer()
    let rippleHostLayer = CALayer()
    let highlightLayer = CursorHighlightLayer()
    let lensView = LensView()
    let assistantGlowLayer = AssistantGlowLayer()
    let assistantPointerLayer = AssistantPointerLayer()

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        spotlightLayer.isHidden = true
        highlightLayer.isHidden = true
        zoomLayer.isHidden = true
        zoomLayer.contentsGravity = .resize
        zoomLayer.frame = bounds
        highlightFadeLayer.frame = bounds
        highlightFadeLayer.addSublayer(highlightLayer)
        layer?.addSublayer(zoomLayer)
        layer?.addSublayer(spotlightLayer)
        layer?.addSublayer(rippleHostLayer)
        layer?.addSublayer(highlightFadeLayer)
        assistantGlowLayer.place(in: bounds)
        layer?.addSublayer(assistantGlowLayer)
        assistantPointerLayer.place(in: bounds)
        layer?.addSublayer(assistantPointerLayer)
        addSubview(lensView)
        zoomLayer.zPosition = 0
        spotlightLayer.zPosition = 1
        lensView.layer?.zPosition = 2
        rippleHostLayer.zPosition = 3
        highlightFadeLayer.zPosition = 4
        assistantGlowLayer.zPosition = 5
        assistantPointerLayer.zPosition = 6
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        let scale = window?.backingScaleFactor ?? 2
        [
            zoomLayer, highlightFadeLayer, spotlightLayer, rippleHostLayer, highlightLayer, assistantGlowLayer,
            assistantPointerLayer,
        ].forEach {
            $0.contentsScale = scale
        }
    }

    func apply(_ settings: AppSettings, spotlightGeometry: SpotlightGeometry) {
        CATransaction.withoutActions {
            highlightLayer.apply(settings.highlight)
            spotlightLayer.apply(settings.spotlight, geometry: spotlightGeometry)
            spotlightLayer.isHidden = !settings.spotlightEnabled
            zoomLayer.isHidden = !(settings.zoomEnabled && settings.zoom.mode == .fullScreen)
        }
    }
}
