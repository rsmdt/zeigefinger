import AppKit
import ZeigefingerCore

@MainActor
final class ClickMonitor {
    private static let clickEvents: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown]

    private var monitors: [Any] = []

    init(onClick: @escaping @MainActor (CGPoint, MouseButton) -> Void) {
        let handle: @MainActor (NSEvent) -> Void = { event in
            onClick(NSEvent.mouseLocation, event.type == .rightMouseDown ? .right : .left)
        }
        if let global = NSEvent.addGlobalMonitorForEvents(
            matching: Self.clickEvents,
            handler: { event in
                MainActor.assumeIsolated { handle(event) }
            })
        {
            monitors.append(global)
        }
        if let local = NSEvent.addLocalMonitorForEvents(
            matching: Self.clickEvents,
            handler: { event in
                MainActor.assumeIsolated { handle(event) }
                return event
            })
        {
            monitors.append(local)
        }
    }

    isolated deinit {
        monitors.forEach(NSEvent.removeMonitor)
    }
}
