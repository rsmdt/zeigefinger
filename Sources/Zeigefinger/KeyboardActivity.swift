import CoreGraphics
import QuartzCore
import Synchronization

enum KeyboardActivity {
    private static let lastOwnShortcut = Mutex<CFTimeInterval>(0)

    static var secondsSinceKeyPress: Double {
        CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown)
    }

    static var secondsSinceOwnShortcut: Double {
        CACurrentMediaTime() - lastOwnShortcut.withLock { $0 }
    }

    static func ownShortcutUsed() {
        lastOwnShortcut.withLock { $0 = CACurrentMediaTime() }
    }
}
