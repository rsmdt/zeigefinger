import AppKit
import ZeigefingerCore

final class SpotlightLayer: CAGradientLayer {
    override init() {
        super.init()
        type = .radial
        startPoint = CGPoint(x: 0.5, y: 0.5)
        endPoint = CGPoint(x: 1, y: 1)
    }

    override init(layer: Any) {
        super.init(layer: layer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    func apply(_ spotlight: SpotlightSettings, geometry: SpotlightGeometry) {
        let clear = NSColor.black.withAlphaComponent(0).cgColor
        let dimmed = NSColor.black.withAlphaComponent(spotlight.dim).cgColor
        bounds = CGRect(origin: .zero, size: geometry.layerSize)
        colors = [clear, clear, dimmed, dimmed]
        locations = [0, geometry.clearUntil, geometry.fullDimFrom, 1].map { NSNumber(value: $0) }
    }
}
