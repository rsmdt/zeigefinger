import AppKit
import CoreImage
import ZeigefingerCore

final class LensView: NSView {
    private static let rimWidth: CGFloat = 6
    private static let shadowOpacity: Float = 0.35
    private static let shadowRadius: CGFloat = 14
    private static let shadowOffset = CGSize(width: 0, height: -6)

    private let glass = NSGlassEffectView()
    private let opticsView = NSView()
    private let contentLayer = CALayer()
    private var effect = LensEffect.loupe
    private var cornerRadius: CGFloat = 0

    var contentLayers: [CALayer] { [contentLayer] }

    init() {
        let side = CGFloat(ZoomSettings().lensSize)
        super.init(frame: CGRect(x: 0, y: 0, width: side, height: side))
        wantsLayer = true
        opticsView.wantsLayer = true
        opticsView.layerUsesCoreImageFilters = true
        opticsView.layer?.masksToBounds = true
        opticsView.layer?.cornerCurve = .continuous
        opticsView.layer?.backgroundColor = NSColor.black.cgColor
        contentLayer.contentsGravity = .resize
        opticsView.layer?.addSublayer(contentLayer)
        glass.style = .clear
        addSubview(glass)
        addSubview(opticsView)
        layer?.shadowOpacity = Self.shadowOpacity
        layer?.shadowRadius = Self.shadowRadius
        layer?.shadowOffset = Self.shadowOffset
        isHidden = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    func apply(effect: LensEffect, cornerRadius: Double) {
        self.effect = effect
        self.cornerRadius = cornerRadius
        glass.cornerRadius = cornerRadius
        needsLayout = true
        layoutSubtreeIfNeeded()
        CATransaction.withoutActions { layoutOptics() }
    }

    func setContentsRect(_ rect: CGRect) {
        contentLayer.contentsRect = rect
    }

    override func layout() {
        super.layout()
        glass.frame = bounds
        opticsView.frame = bounds.insetBy(dx: Self.rimWidth, dy: Self.rimWidth)
        CATransaction.withoutActions { layoutOptics() }
    }

    private func layoutOptics() {
        let content = opticsView.bounds
        opticsView.layer?.cornerRadius = max(0, cornerRadius - Self.rimWidth)
        contentLayer.frame = content
        contentLayer.filters = bulgeFilter(in: content).map { [$0] }
        let radius = min(cornerRadius, min(bounds.width, bounds.height) / 2)
        layer?.shadowPath = CGPath(roundedRect: bounds, cornerWidth: radius, cornerHeight: radius, transform: nil)
    }

    private func bulgeFilter(in content: CGRect) -> CIFilter? {
        guard effect.bulge > 0, let bump = CIFilter(name: "CIBumpDistortion") else { return nil }
        bump.setValue(CIVector(x: content.midX, y: content.midY), forKey: kCIInputCenterKey)
        bump.setValue(min(content.width, content.height) / 2, forKey: kCIInputRadiusKey)
        bump.setValue(effect.bulge, forKey: kCIInputScaleKey)
        return bump
    }
}
