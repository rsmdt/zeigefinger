import AppKit

@MainActor
enum MenuBarIcon {
    private static let tip = CGPoint(x: 517, y: 447)
    private static let rayAngles: [Double] = [135, 180, 225, 270, 315]
    private static let rayStart: Double = 140
    private static let rayEnd: Double = 250
    private static let rayWidth: CGFloat = 56
    private static let pointerOffsets: [CGPoint] = [
        CGPoint(x: 0, y: 0), CGPoint(x: 0, y: 340), CGPoint(x: 80, y: 260), CGPoint(x: 130, y: 380),
        CGPoint(x: 180, y: 360), CGPoint(x: 130, y: 240), CGPoint(x: 240, y: 240),
    ]
    private static let designBounds = CGRect(x: 239, y: 169, width: 546, height: 686)
    private static let size = NSSize(width: 18, height: 18)

    static let image: NSImage = {
        let image = NSImage(size: size, flipped: true) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            draw(in: context, rect: rect)
            return true
        }
        image.isTemplate = true
        return image
    }()

    static let assistantImage: NSImage = {
        let image = NSImage(size: size, flipped: true) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.saveGState()
            draw(in: context, rect: rect)
            context.restoreGState()
            let badge = CGRect(x: rect.maxX - 5.5, y: rect.maxY - 5.5, width: 5.5, height: 5.5)
            context.setBlendMode(.clear)
            context.fillEllipse(in: badge.insetBy(dx: -1.5, dy: -1.5))
            context.setBlendMode(.normal)
            context.setFillColor(NSColor.black.cgColor)
            context.fillEllipse(in: badge)
            return true
        }
        image.isTemplate = true
        return image
    }()

    static func draw(in context: CGContext, rect: CGRect) {
        let scale = min(rect.width / designBounds.width, rect.height / designBounds.height)
        context.translateBy(x: rect.midX, y: rect.midY)
        context.scaleBy(x: scale, y: scale)
        context.translateBy(x: -designBounds.midX, y: -designBounds.midY)
        context.setStrokeColor(NSColor.black.cgColor)
        context.setFillColor(NSColor.black.cgColor)
        context.setLineWidth(rayWidth)
        context.setLineCap(.round)
        for degrees in rayAngles {
            let angle = degrees * .pi / 180
            context.move(to: CGPoint(x: tip.x + rayStart * cos(angle), y: tip.y + rayStart * sin(angle)))
            context.addLine(to: CGPoint(x: tip.x + rayEnd * cos(angle), y: tip.y + rayEnd * sin(angle)))
        }
        context.strokePath()
        context.addLines(between: pointerOffsets.map { CGPoint(x: tip.x + $0.x, y: tip.y + $0.y) })
        context.closePath()
        context.fillPath()
    }
}
