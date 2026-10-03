import AppKit
import SwiftUI

struct CaptureExclusion: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        WindowSharingDisabler()
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}

final class WindowSharingDisabler: NSView {
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.sharingType = .none
    }
}
