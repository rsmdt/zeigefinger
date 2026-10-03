import AppKit

final class LensView: NSView {
    private static let rimWidth: CGFloat = 6

    private let glass = NSGlassEffectView()
    private let glassContent = InsetContentView(inset: LensView.rimWidth)
    private let contentView = NSView()
    let contentLayer = CALayer()

    init() {
        super.init(frame: .zero)
        contentView.wantsLayer = true
        contentView.layer?.masksToBounds = true
        contentView.layer?.cornerCurve = .continuous
        contentView.layer?.backgroundColor = NSColor.black.cgColor
        contentLayer.contentsGravity = .resize
        contentView.layer?.addSublayer(contentLayer)
        glassContent.addSubview(contentView)
        glass.style = .clear
        glass.contentView = glassContent
        addSubview(glass)
        isHidden = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    func apply(cornerRadius: Double) {
        glass.cornerRadius = cornerRadius
        contentView.layer?.cornerRadius = max(0, cornerRadius - Self.rimWidth)
    }

    override func layout() {
        super.layout()
        glass.frame = bounds
        glassContent.frame = glass.bounds
        CATransaction.withoutActions {
            contentLayer.frame = contentView.bounds
        }
    }
}
