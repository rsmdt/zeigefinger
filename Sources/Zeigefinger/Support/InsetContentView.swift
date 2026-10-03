import AppKit

final class InsetContentView: NSView {
    private let inset: CGFloat

    init(inset: CGFloat) {
        self.inset = inset
        super.init(frame: .zero)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func resizeSubviews(withOldSize oldSize: NSSize) {
        for subview in subviews {
            subview.frame = bounds.insetBy(dx: inset, dy: inset)
        }
    }
}
