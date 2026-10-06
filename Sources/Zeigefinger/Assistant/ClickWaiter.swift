import AppKit
import ZeigefingerCore

@MainActor
final class ClickWaiter {
    struct Click {
        let location: CGPoint
        let button: MouseButton
    }

    private var continuation: CheckedContinuation<Click?, Never>?
    private var monitor: ClickMonitor?
    private var timeout: Task<Void, Never>?

    func nextClick(within seconds: Double) async -> Click? {
        await withCheckedContinuation { continuation in
            self.continuation = continuation
            monitor = ClickMonitor { [weak self] location, button in
                self?.finish(Click(location: location, button: button))
            }
            timeout = Task { [weak self] in
                try? await Task.sleep(for: .seconds(seconds))
                self?.finish(nil)
            }
        }
    }

    private func finish(_ click: Click?) {
        guard let continuation else { return }
        self.continuation = nil
        monitor = nil
        timeout?.cancel()
        continuation.resume(returning: click)
    }
}
