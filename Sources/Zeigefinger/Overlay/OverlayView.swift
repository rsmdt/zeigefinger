import AppKit
import QuartzCore
import ZeigefingerCore

final class OverlayView: NSView {
    let zoomLayer = CALayer()
    let highlightFadeLayer = CALayer()
    let spotlightLayer = SpotlightLayer()
    let rippleHostLayer = CALayer()
    let highlightLayer = CursorHighlightLayer()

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
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        let scale = window?.backingScaleFactor ?? 2
        [zoomLayer, highlightFadeLayer, spotlightLayer, rippleHostLayer, highlightLayer].forEach {
            $0.contentsScale = scale
        }
    }

    func apply(_ settings: AppSettings, spotlightGeometry: SpotlightGeometry) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        highlightLayer.apply(settings.highlight)
        spotlightLayer.apply(settings.spotlight, geometry: spotlightGeometry)
        spotlightLayer.isHidden = !settings.spotlightEnabled
        zoomLayer.isHidden = !settings.zoomEnabled
        CATransaction.commit()
    }
}
