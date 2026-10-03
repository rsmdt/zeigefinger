import AppKit

extension NSEvent {
    @MainActor
    static func addMonitors(
        matching mask: NSEvent.EventTypeMask,
        handler: @escaping @MainActor (NSEvent) -> Void
    ) -> [Any] {
        let global = addGlobalMonitorForEvents(matching: mask) { event in
            MainActor.assumeIsolated { handler(event) }
        }
        let local = addLocalMonitorForEvents(matching: mask) { event in
            MainActor.assumeIsolated { handler(event) }
            return event
        }
        return [global, local].compactMap(\.self)
    }
}
