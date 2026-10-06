import AppKit
import Foundation
import MCP
import Observation
import ZeigefingerCore

@MainActor
@Observable
final class AssistantController {
    private static let approvalsKey = "assistantApprovals"

    private let store: SettingsStore
    private(set) var approvals = AssistantApprovals.decoded(from: UserDefaults.standard.data(forKey: approvalsKey)) {
        didSet { UserDefaults.standard.set(approvals.encoded(), forKey: Self.approvalsKey) }
    }
    private(set) var connectedAssistants: [String] = []

    init(store: SettingsStore) {
        self.store = store
    }

    func connect(_ name: String) {
        connectedAssistants.append(name)
    }

    func disconnect(_ name: String) {
        if let index = connectedAssistants.firstIndex(of: name) {
            connectedAssistants.remove(at: index)
        }
    }

    func setAllowed(_ name: String, _ isAllowed: Bool) {
        approvals.record(name, isAllowed: isAllowed)
    }

    func forget(_ name: String) {
        approvals.forget(name)
    }

    func call(_ toolName: String, from assistant: String?) -> CallTool.Result {
        guard let assistant else { return failure("The assistant didn't introduce itself.") }
        if approvals.decision(for: assistant, isEnabled: store.settings.assistantEnabled) == .needsApproval {
            approvals.record(assistant, isAllowed: askForApproval(of: assistant))
        }
        switch approvals.decision(for: assistant, isEnabled: store.settings.assistantEnabled) {
        case .disabled:
            return failure(
                "Assistant mode is off in \(AppInfo.name). Ask the user to turn it on in \(AppInfo.name) Settings → Assistant."
            )
        case .refused, .needsApproval:
            return failure(
                "The user hasn't allowed \(assistant) to use \(AppInfo.name). They can change this in \(AppInfo.name) Settings → Assistant."
            )
        case .allowed:
            break
        }
        switch AssistantTool(rawValue: toolName) {
        case .context: return success(AssistantContext.current)
        case nil: return failure("Unknown tool: \(toolName)")
        }
    }

    private func askForApproval(of assistant: String) -> Bool {
        NSApp.activate()
        let alert = NSAlert()
        alert.messageText = "Allow “\(assistant)” to use \(AppInfo.name)?"
        alert.informativeText =
            "It can see your displays and which app is in front. You can change this anytime in Settings → Assistant."
        alert.addButton(withTitle: "Allow")
        alert.addButton(withTitle: "Don’t Allow")
        return alert.runModal() == .alertFirstButtonReturn
    }

    private func success(_ value: some Encodable) -> CallTool.Result {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(value) else { return failure("Couldn't encode the result.") }
        return CallTool.Result(
            content: [.text(text: String(decoding: data, as: UTF8.self), annotations: nil, _meta: nil)], isError: false)
    }

    private func failure(_ message: String) -> CallTool.Result {
        CallTool.Result(content: [.text(text: message, annotations: nil, _meta: nil)], isError: true)
    }
}

private struct AssistantContext: Encodable {
    struct Frame: Encodable {
        let x: CGFloat
        let y: CGFloat
        let width: CGFloat
        let height: CGFloat
    }

    struct Display: Encodable {
        let id: UInt32
        let frame: Frame
        let scale: CGFloat
        let isPrimary: Bool
    }

    struct FrontmostApp: Encodable {
        let name: String?
        let bundleID: String?
        let processID: Int32
    }

    let displays: [Display]
    let frontmostApp: FrontmostApp?

    @MainActor
    static var current: AssistantContext {
        let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
        let displays = NSScreen.screens.map { screen in
            let frame = DisplayCoordinates.topLeftFrame(screen.frame, primaryHeight: primaryHeight)
            return Display(
                id: screen.displayID,
                frame: Frame(x: frame.minX, y: frame.minY, width: frame.width, height: frame.height),
                scale: screen.backingScaleFactor,
                isPrimary: screen == NSScreen.screens.first
            )
        }
        let app = NSWorkspace.shared.frontmostApplication.map {
            FrontmostApp(name: $0.localizedName, bundleID: $0.bundleIdentifier, processID: $0.processIdentifier)
        }
        return AssistantContext(displays: displays, frontmostApp: app)
    }
}
