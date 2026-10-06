import CoreGraphics

public enum DisplayCoordinates {
    public static func localPoint(_ globalPoint: CGPoint, in screenFrame: CGRect) -> CGPoint {
        CGPoint(x: globalPoint.x - screenFrame.minX, y: globalPoint.y - screenFrame.minY)
    }

    public static func topLeftFrame(_ frame: CGRect, primaryHeight: CGFloat) -> CGRect {
        CGRect(x: frame.minX, y: primaryHeight - frame.maxY, width: frame.width, height: frame.height)
    }

    public static func topLeftPoint(_ point: CGPoint, primaryHeight: CGFloat) -> CGPoint {
        CGPoint(x: point.x, y: primaryHeight - point.y)
    }

    public static func layerPoint(_ point: CGPoint, inDisplay display: CGRect) -> CGPoint {
        CGPoint(x: point.x - display.minX, y: display.height - (point.y - display.minY))
    }

    public static func layerRect(_ rect: CGRect, inDisplay display: CGRect) -> CGRect {
        CGRect(
            x: rect.minX - display.minX, y: display.height - (rect.maxY - display.minY), width: rect.width,
            height: rect.height)
    }

    public static func indexOfScreen(containing point: CGPoint, frames: [CGRect]) -> Int? {
        if let index = frames.firstIndex(where: { $0.contains(point) }) {
            return index
        }
        return frames.firstIndex { frame in
            point.x >= frame.minX && point.x <= frame.maxX && point.y >= frame.minY && point.y <= frame.maxY
        }
    }
}
