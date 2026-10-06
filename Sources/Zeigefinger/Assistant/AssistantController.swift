import AppKit
import Foundation
import MCP
import Observation
import ZeigefingerCore

@MainActor
@Observable
final class AssistantController {
    private static let approvalsKey = "assistantApprovals"
    private static let defaultDepth = 25
    private static let defaultMaxCharacters = 50_000
    private static let scaleRange = 0.1...2.0

    private let store: SettingsStore
    private let registry = ElementRegistry()
    private(set) var approvals = AssistantApprovals.decoded(from: UserDefaults.standard.data(forKey: approvalsKey)) {
        didSet { UserDefaults.standard.set(approvals.encoded(), forKey: Self.approvalsKey) }
    }
    private(set) var connectedAssistants: [String] = []
    private(set) var isWorking = false
    private var activity = AssistantActivity()
    private var workEnd: Task<Void, Never>?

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

    func call(_ toolName: String, arguments: [String: Value]?, from assistant: String?) async -> CallTool.Result {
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
        beginWork()
        defer { endWork() }
        switch AssistantTool(rawValue: toolName) {
        case .context: return success(AssistantContext.current)
        case .readUI: return await readUI(arguments)
        case .find: return await find(arguments)
        case .screenshot: return await screenshot(arguments)
        case nil: return failure("Unknown tool: \(toolName)")
        }
    }

    private func beginWork() {
        activity.begin()
        updateWorking()
    }

    private func endWork() {
        activity.end(at: Date.timeIntervalSinceReferenceDate)
        updateWorking()
    }

    private func updateWorking() {
        let now = Date.timeIntervalSinceReferenceDate
        isWorking = activity.isWorking(at: now)
        workEnd?.cancel()
        guard let stopsWorking = activity.stopsWorking, stopsWorking > now else { return }
        workEnd = Task { [weak self] in
            try? await Task.sleep(for: .seconds(stopsWorking - now))
            guard !Task.isCancelled else { return }
            self?.updateWorking()
        }
    }

    private func readUI(_ arguments: [String: Value]?) async -> CallTool.Result {
        guard Permissions.hasAccessibility else { return failure(accessibilityMissing) }
        let depth = arguments.number("depth").map(Int.init) ?? Self.defaultDepth
        let maxCharacters = arguments.number("max_chars").map(Int.init) ?? Self.defaultMaxCharacters
        let filter = arguments.string("filter").flatMap(UITreeFilter.init) ?? .interactive
        let registry = registry
        if let ref = arguments.string("ref") {
            guard let handle = registry.handle(for: ref) else { return failure(unknownRef(ref)) }
            let tree = await Task.detached {
                AccessibilityReader.subtree(handle, depth: depth, registry: registry)
            }.value
            return text(UITreeRenderer.render(tree, filter: filter, maxCharacters: maxCharacters))
        }
        guard let app = runningApp(arguments.string("app")) else { return failure(unknownApp(arguments.string("app"))) }
        let processID = app.processIdentifier
        let windows = await Task.detached {
            AccessibilityReader.windows(ofProcess: processID, depth: depth, registry: registry)
        }.value
        guard !windows.isEmpty else { return text("\(describe(app)) has no open windows.") }
        return text(
            describe(app) + ". Frames are (x,y w×h) in global top-left points.\n"
                + UITreeRenderer.render(windows, filter: filter, maxCharacters: maxCharacters))
    }

    private func find(_ arguments: [String: Value]?) async -> CallTool.Result {
        guard Permissions.hasAccessibility else { return failure(accessibilityMissing) }
        guard let query = arguments.string("query"), !query.isEmpty else { return failure("find needs a query.") }
        guard let app = runningApp(arguments.string("app")) else { return failure(unknownApp(arguments.string("app"))) }
        let processID = app.processIdentifier
        let registry = registry
        let depth = Self.defaultDepth
        let windows = await Task.detached {
            AccessibilityReader.windows(ofProcess: processID, depth: depth, registry: registry)
        }.value
        let matches = UIElementSearch.find(query, in: windows)
        guard !matches.isEmpty else {
            return text("Nothing in \(describe(app)) matches “\(query)”. Try other keywords, or read_ui.")
        }
        return text(
            "Matches in \(describe(app)), best first:\n"
                + matches.map { UITreeRenderer.line(for: $0) }.joined(separator: "\n"))
    }

    private func screenshot(_ arguments: [String: Value]?) async -> CallTool.Result {
        guard Permissions.hasScreenRecording else {
            return failure(
                "\(AppInfo.name) doesn't have Screen Recording yet. Ask the user to allow it in \(AppInfo.name) Settings → Assistant, then relaunch \(AppInfo.name)."
            )
        }
        let displays = AssistantContext.current.displays
        let region = arguments.object("region").flatMap { region -> CGRect? in
            guard let x = Optional(region).number("x"), let y = Optional(region).number("y"),
                let width = Optional(region).number("width"), let height = Optional(region).number("height")
            else { return nil }
            return CGRect(x: x, y: y, width: width, height: height)
        }
        let requestedID = arguments.number("display").map { UInt32($0) }
        let display =
            requestedID.flatMap { id in displays.first { $0.id == id } }
            ?? region.flatMap { region in displays.first { $0.rect.contains(region.origin) } }
            ?? displays.first { $0.isPrimary }
        guard let display else { return failure("No display matches. context lists the displays.") }
        let area = region.map { $0.intersection(display.rect) } ?? display.rect
        guard !area.isNull, area.width >= 1, area.height >= 1 else {
            return failure("The region doesn't overlap display \(display.id).")
        }
        let scale = min(max(arguments.number("scale") ?? 1, Self.scaleRange.lowerBound), Self.scaleRange.upperBound)
        do {
            let capture = try await AssistantScreenshot.capture(
                displayID: display.id, displayFrame: display.rect, area: area, scale: scale)
            let mapping =
                "Display \(display.id), area (\(Int(area.minX)),\(Int(area.minY)) \(Int(area.width))×\(Int(area.height))) in global points; image \(capture.width)×\(capture.height) px. Global point = (\(Int(area.minX)) + px / \(String(format: "%g", scale)), \(Int(area.minY)) + py / \(String(format: "%g", scale)))."
            return CallTool.Result(
                content: [
                    .text(text: mapping, annotations: nil, _meta: nil),
                    .image(
                        data: capture.jpeg.base64EncodedString(), mimeType: "image/jpeg", annotations: nil, _meta: nil),
                ],
                isError: false)
        } catch {
            return failure("The screenshot failed: \(error.localizedDescription)")
        }
    }

    private func runningApp(_ argument: String?) -> NSRunningApplication? {
        guard let argument, !argument.isEmpty else { return NSWorkspace.shared.frontmostApplication }
        let apps = NSWorkspace.shared.runningApplications.sorted { first, _ in first.activationPolicy == .regular }
        if let processID = Int32(argument) {
            return apps.first { $0.processIdentifier == processID }
        }
        return apps.first { $0.bundleIdentifier?.caseInsensitiveCompare(argument) == .orderedSame }
            ?? apps.first { $0.localizedName?.caseInsensitiveCompare(argument) == .orderedSame }
    }

    private func describe(_ app: NSRunningApplication) -> String {
        "\(app.localizedName ?? "App") (\(app.bundleIdentifier ?? "no bundle ID"), pid \(app.processIdentifier))"
    }

    private var accessibilityMissing: String {
        "\(AppInfo.name) doesn't have the Accessibility permission. Ask the user to allow it in \(AppInfo.name) Settings → Assistant."
    }

    private func unknownApp(_ argument: String?) -> String {
        "No running app matches “\(argument ?? "")”. context lists the running apps."
    }

    private func unknownRef(_ ref: String) -> String {
        "Unknown ref \(ref). Refs come from read_ui or find; read the app again for fresh refs."
    }

    private func askForApproval(of assistant: String) -> Bool {
        NSApp.activate()
        let alert = NSAlert()
        alert.messageText = "Allow “\(assistant)” to use \(AppInfo.name)?"
        alert.informativeText =
            "It can read the controls of your apps and take screenshots while assistant mode is on. You can change this anytime in Settings → Assistant."
        alert.addButton(withTitle: "Allow")
        alert.addButton(withTitle: "Don’t Allow")
        return alert.runModal() == .alertFirstButtonReturn
    }

    private func success(_ value: some Encodable) -> CallTool.Result {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(value) else { return failure("Couldn't encode the result.") }
        return text(String(decoding: data, as: UTF8.self))
    }

    private func text(_ message: String) -> CallTool.Result {
        CallTool.Result(content: [.text(text: message, annotations: nil, _meta: nil)], isError: false)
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

        var rect: CGRect {
            CGRect(x: frame.x, y: frame.y, width: frame.width, height: frame.height)
        }
    }

    struct App: Encodable {
        let name: String?
        let bundleID: String?
        let processID: Int32
    }

    let displays: [Display]
    let frontmostApp: App?
    let apps: [App]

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
        let apps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }.map(app)
        return AssistantContext(
            displays: displays, frontmostApp: NSWorkspace.shared.frontmostApplication.map(app), apps: apps)
    }

    private static func app(_ application: NSRunningApplication) -> App {
        App(
            name: application.localizedName, bundleID: application.bundleIdentifier,
            processID: application.processIdentifier)
    }
}
