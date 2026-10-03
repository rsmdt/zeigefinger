import AppKit
import CoreImage
import ZeigefingerCore

final class LensView: NSView {
    private static let shadowOpacity: Float = 0.35
    private static let shadowRadius: CGFloat = 14
    private static let shadowOffset = CGSize(width: 0, height: -6)

    private let glass = NSGlassEffectView()
    private let opticsView = NSView()
    private let baseLayer = CALayer()
    private let redLayer = CALayer()
    private let blueLayer = CALayer()
    private let rimLayer = CAGradientLayer()
    private let rimMask = CAShapeLayer()
    private var optics = LensEffect.plain.optics
    private var cornerRadius: CGFloat = 0

    var contentLayers: [CALayer] { [baseLayer, redLayer, blueLayer] }

    init() {
        let side = CGFloat(ZoomSettings().lensSize)
        super.init(frame: CGRect(x: 0, y: 0, width: side, height: side))
        wantsLayer = true
        opticsView.wantsLayer = true
        opticsView.layerUsesCoreImageFilters = true
        opticsView.layer?.masksToBounds = true
        opticsView.layer?.cornerCurve = .continuous
        opticsView.layer?.backgroundColor = NSColor.black.cgColor
        for layer in contentLayers {
            layer.contentsGravity = .resize
            opticsView.layer?.addSublayer(layer)
        }
        rimLayer.type = .conic
        rimLayer.startPoint = CGPoint(x: 0.5, y: 0.5)
        rimLayer.endPoint = CGPoint(x: 0.5, y: 0)
        rimMask.fillColor = nil
        rimMask.strokeColor = NSColor.black.cgColor
        rimLayer.mask = rimMask
        glass.style = .clear
        addSubview(glass)
        addSubview(opticsView)
        layer?.addSublayer(rimLayer)
        rimLayer.zPosition = 10
        isHidden = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    func apply(effect: LensEffect, cornerRadius: Double) {
        optics = effect.optics
        self.cornerRadius = cornerRadius
        glass.isHidden = optics.rim != .glass
        glass.cornerRadius = cornerRadius
        rimLayer.colors = Self.rimColors(for: optics.rim)
        needsLayout = true
        layoutSubtreeIfNeeded()
        CATransaction.withoutActions { layoutOptics() }
    }

    func setContentsRect(_ rect: CGRect) {
        for layer in contentLayers {
            layer.contentsRect = rect
        }
    }

    override func layout() {
        super.layout()
        glass.frame = bounds
        opticsView.frame = bounds.insetBy(dx: contentInset, dy: contentInset)
        CATransaction.withoutActions { layoutOptics() }
    }

    private var contentInset: CGFloat {
        optics.rim == .glass ? optics.rimWidth : 0
    }

    private func layoutOptics() {
        let content = opticsView.bounds
        opticsView.layer?.cornerRadius = max(0, cornerRadius - contentInset)
        layoutContent(in: content)
        layoutRim()
        layoutShadow()
    }

    private func layoutContent(in content: CGRect) {
        let fringe = CGFloat(optics.chromaticFringe)
        let hasFringe = fringe > 0
        for layer in contentLayers {
            layer.transform = CATransform3DIdentity
            layer.frame = content
        }
        var baseFilters = bulgeFilters(in: content)
        if hasFringe {
            baseFilters.insert(Self.channelFilter(red: 0, green: 1, blue: 0), at: 0)
            redLayer.filters = [Self.channelFilter(red: 1, green: 0, blue: 0)]
            blueLayer.filters = [Self.channelFilter(red: 0, green: 0, blue: 1)]
            redLayer.compositingFilter = CIFilter(name: "CIAdditionCompositing")
            blueLayer.compositingFilter = CIFilter(name: "CIAdditionCompositing")
            redLayer.transform = CATransform3DMakeScale(1 + fringe, 1 + fringe, 1)
            blueLayer.transform = CATransform3DMakeScale(1 - fringe, 1 - fringe, 1)
        }
        baseLayer.filters = baseFilters.isEmpty ? nil : baseFilters
        redLayer.isHidden = !hasFringe
        blueLayer.isHidden = !hasFringe
    }

    private func bulgeFilters(in content: CGRect) -> [CIFilter] {
        guard optics.bulge > 0, let bump = CIFilter(name: "CIBumpDistortion") else { return [] }
        bump.setValue(CIVector(x: content.midX, y: content.midY), forKey: kCIInputCenterKey)
        bump.setValue(min(content.width, content.height) / 2, forKey: kCIInputRadiusKey)
        bump.setValue(optics.bulge, forKey: kCIInputScaleKey)
        return [bump]
    }

    private func layoutRim() {
        let width = CGFloat(optics.rimWidth)
        rimLayer.frame = bounds
        rimMask.frame = bounds
        rimMask.lineWidth = width
        let ring = bounds.insetBy(dx: width / 2, dy: width / 2)
        let radius = max(0, min(cornerRadius - width / 2, min(ring.width, ring.height) / 2))
        rimMask.path = CGPath(roundedRect: ring, cornerWidth: radius, cornerHeight: radius, transform: nil)
        rimLayer.isHidden = optics.rim == .glass
    }

    private func layoutShadow() {
        layer?.shadowOpacity = optics.castsShadow ? Self.shadowOpacity : 0
        layer?.shadowRadius = Self.shadowRadius
        layer?.shadowOffset = Self.shadowOffset
        let radius = min(cornerRadius, min(bounds.width, bounds.height) / 2)
        layer?.shadowPath = CGPath(roundedRect: bounds, cornerWidth: radius, cornerHeight: radius, transform: nil)
    }

    private static func channelFilter(red: CGFloat, green: CGFloat, blue: CGFloat) -> CIFilter {
        let filter = CIFilter(name: "CIColorMatrix")
        filter?.setValue(CIVector(x: red, y: 0, z: 0, w: 0), forKey: "inputRVector")
        filter?.setValue(CIVector(x: 0, y: green, z: 0, w: 0), forKey: "inputGVector")
        filter?.setValue(CIVector(x: 0, y: 0, z: blue, w: 0), forKey: "inputBVector")
        filter?.setValue(CIVector(x: 0, y: 0, z: 0, w: 1), forKey: "inputAVector")
        return filter ?? CIFilter()
    }

    private static func rimColors(for rim: LensRim) -> [CGColor] {
        let hexes: [UInt32] =
            switch rim {
            case .glass: []
            case .metal: [0xD9D9DE, 0xFFFFFF, 0x8E8E93, 0xC7C7CC, 0x636366, 0xE5E5EA, 0xD9D9DE]
            case .dark: [0x2C2C2E, 0x48484A, 0x1C1C1E, 0x3A3A3C, 0x2C2C2E]
            case .barrel: [0x111111, 0x2B2B2B, 0x0A0A0A, 0x222222, 0x111111]
            }
        return hexes.map { NSColor(RGBAColor(rgb: $0)).cgColor }
    }
}
