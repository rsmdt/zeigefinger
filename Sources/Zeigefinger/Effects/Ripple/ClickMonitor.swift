import AppKit
import ZeigefingerCore

@MainActor
final class ClickMonitor {
    private static let clickEvents: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown]

    private var monitors: [Any] = []

    init(onClick: @escaping @MainActor (CGPoint, MouseButton) -> Void) {
        monitors = NSEvent.addMonitors(matching: Self.clickEvents) { event in
            onClick(NSEvent.mouseLocation, event.type == .rightMouseDown ? .right : .left)
        }
    }

    isolated deinit {
        monitors.forEach(NSEvent.removeMonitor)
    }
}
