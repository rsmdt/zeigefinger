import ApplicationServices
import Synchronization

struct AXHandle: @unchecked Sendable {
    let element: AXUIElement
}

final class ElementRegistry: Sendable {
    static let capacity = 20_000

    private struct State {
        var handles: [Int: AXHandle] = [:]
        var lastID = 0
    }

    private let state = Mutex(State())

    func register(_ element: AXUIElement) -> String {
        let handle = AXHandle(element: element)
        return state.withLock { state in
            state.lastID += 1
            state.handles[state.lastID] = handle
            if state.handles.count > Self.capacity {
                let oldestKept = state.lastID - Self.capacity / 2
                state.handles = state.handles.filter { $0.key > oldestKept }
            }
            return "e\(state.lastID)"
        }
    }

    func handle(for ref: String) -> AXHandle? {
        guard ref.hasPrefix("e"), let id = Int(ref.dropFirst()) else { return nil }
        return state.withLock { $0.handles[id] }
    }
}
