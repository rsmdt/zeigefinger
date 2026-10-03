import CoreGraphics

public enum BubbleCorner: Sendable, CaseIterable {
    case topLeft
    case topRight
    case bottomLeft
    case bottomRight
}

public struct BubblePlacement: Codable, Equatable, Sendable {
    public static let defaultPlacement = BubblePlacement(displayID: nil, relativeX: 1, relativeY: 0)

    public var displayID: UInt32?
    public var relativeX: Double
    public var relativeY: Double

    public init(displayID: UInt32?, relativeX: Double, relativeY: Double) {
        self.displayID = displayID
        self.relativeX = relativeX.clamped(to: 0...1)
        self.relativeY = relativeY.clamped(to: 0...1)
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            displayID: try? container.decodeIfPresent(UInt32.self, forKey: .displayID),
            relativeX: container.value(.relativeX, default: Self.defaultPlacement.relativeX),
            relativeY: container.value(.relativeY, default: Self.defaultPlacement.relativeY)
        )
    }

    public var nearestCorner: BubbleCorner {
        switch (relativeX >= 0.5, relativeY >= 0.5) {
        case (false, true): .topLeft
        case (true, true): .topRight
        case (false, false): .bottomLeft
        case (true, false): .bottomRight
        }
    }

    public func resolved(availableDisplayIDs: [UInt32], mainDisplayID: UInt32) -> BubblePlacement {
        if let displayID, availableDisplayIDs.contains(displayID) {
            return self
        }
        if displayID == nil {
            return BubblePlacement(displayID: mainDisplayID, relativeX: relativeX, relativeY: relativeY)
        }
        let corner = nearestCorner
        return BubblePlacement(
            displayID: mainDisplayID,
            relativeX: corner == .topLeft || corner == .bottomLeft ? 0 : 1,
            relativeY: corner == .bottomLeft || corner == .bottomRight ? 0 : 1
        )
    }
}

public enum BubbleLayout {
    public static let margin: CGFloat = 24
    public static let snapDistance: CGFloat = 60

    public static func freeArea(for size: CGSize, in visibleFrame: CGRect) -> CGRect {
        let inset = visibleFrame.insetBy(dx: margin, dy: margin)
        return CGRect(
            x: inset.minX,
            y: inset.minY,
            width: max(0, inset.width - size.width),
            height: max(0, inset.height - size.height)
        )
    }

    public static func origin(for placement: BubblePlacement, size: CGSize, in visibleFrame: CGRect) -> CGPoint {
        let area = freeArea(for: size, in: visibleFrame)
        return CGPoint(
            x: area.minX + area.width * placement.relativeX, y: area.minY + area.height * placement.relativeY)
    }

    public static func placement(forOrigin origin: CGPoint, size: CGSize, in visibleFrame: CGRect, displayID: UInt32)
        -> BubblePlacement
    {
        let area = freeArea(for: size, in: visibleFrame)
        return BubblePlacement(
            displayID: displayID,
            relativeX: area.width > 0 ? (origin.x - area.minX) / area.width : 0,
            relativeY: area.height > 0 ? (origin.y - area.minY) / area.height : 0
        )
    }

    public static func snappedOrigin(_ proposed: CGPoint, size: CGSize, in visibleFrame: CGRect) -> CGPoint {
        let area = freeArea(for: size, in: visibleFrame)
        return CGPoint(
            x: snap(proposed.x, low: area.minX, high: area.maxX),
            y: snap(proposed.y, low: area.minY, high: area.maxY)
        )
    }

    private static func snap(_ value: CGFloat, low: CGFloat, high: CGFloat) -> CGFloat {
        let clamped = value.clamped(to: low...max(low, high))
        if clamped - low <= snapDistance { return low }
        if high - clamped <= snapDistance { return high }
        return clamped
    }
}

public struct BubbleDisplay: Equatable, Sendable {
    public let id: UInt32
    public let frame: CGRect
    public let visibleFrame: CGRect

    public init(id: UInt32, frame: CGRect, visibleFrame: CGRect) {
        self.id = id
        self.frame = frame
        self.visibleFrame = visibleFrame
    }
}

extension BubbleLayout {
    public static func frame(for placement: BubblePlacement, size: CGSize, displays: [BubbleDisplay]) -> CGRect? {
        guard let main = displays.first else { return nil }
        let resolved = placement.resolved(availableDisplayIDs: displays.map(\.id), mainDisplayID: main.id)
        let display = displays.first { $0.id == resolved.displayID } ?? main
        return CGRect(origin: origin(for: resolved, size: size, in: display.visibleFrame), size: size)
    }

    public static func drop(
        origin: CGPoint,
        size: CGSize,
        displays: [BubbleDisplay]
    ) -> (origin: CGPoint, placement: BubblePlacement)? {
        let center = CGPoint(x: origin.x + size.width / 2, y: origin.y + size.height / 2)
        guard
            let index = DisplayCoordinates.indexOfScreen(containing: center, frames: displays.map(\.frame))
                ?? displays.indices.first
        else { return nil }
        let display = displays[index]
        let snapped = snappedOrigin(origin, size: size, in: display.visibleFrame)
        let placement = placement(forOrigin: snapped, size: size, in: display.visibleFrame, displayID: display.id)
        return (snapped, placement)
    }
}
