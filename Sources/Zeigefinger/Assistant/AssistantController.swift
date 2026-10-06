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
    private(set) var pointer: AssistantPointer?
    private let clickWaiter = ClickWaiter()
    private static let clickTimeoutRange = 1.0...120.0
    private static let defaultClickTimeout = 30.0
    private static let pointMarkerSize: CGFloat = 24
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
        if connectedAssistants.isEmpty {
            pointer = nil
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
        case .point: return await point(arguments)
        case .waitForClick: return await waitForClick(arguments)
        case .clear:
            pointer = nil
            return text("Cleared the assistant pointer.")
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
        if let x = arguments.number("x"), let y = arguments.number("y") {
            let point = CGPoint(x: x, y: y)
            let found = await Task.detached {
                (
                    AccessibilityReader.element(at: point, registry: registry),
                    AccessibilityReader.owner(ofElementAt: point)
                )
            }.value
            guard let element = found.0 else { return failure("No element at (\(Int(x)),\(Int(y))).") }
            let owner =
                found.1.flatMap { NSRunningApplication(processIdentifier: $0) }.map(describe) ?? "an unknown app"
            return text("At (\(Int(x)),\(Int(y))) in \(owner):\n" + UITreeRenderer.line(for: element))
        }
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
            AccessibilityReader.roots(ofProcess: processID, depth: depth, registry: registry)
        }.value
        guard !windows.isEmpty else {
            return text("\(describe(app)) has nothing to read: no windows, menu bar or other elements.")
        }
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
            AccessibilityReader.roots(ofProcess: processID, depth: depth, registry: registry)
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

    private func point(_ arguments: [String: Value]?) async -> CallTool.Result {
        let label = arguments.string("label")
        let emphasis = arguments.string("emphasis").flatMap(AssistantEmphasis.init) ?? .highlight
        let target: CGRect
        let description: String
        if let ref = arguments.string("ref") {
            guard Permissions.hasAccessibility else { return failure(accessibilityMissing) }
            guard let element = await currentElement(ref) else { return failure(unknownRef(ref)) }
            guard let frame = element.frame, !element.isOffscreen else {
                return failure(
                    "\(UITreeRenderer.line(for: element)) isn't visible. Ask the user to scroll it into view, then read_ui again."
                )
            }
            target = frame
            description = UITreeRenderer.line(for: element)
        } else if let x = arguments.number("x"), let y = arguments.number("y") {
            let size = Self.pointMarkerSize
            target = CGRect(x: x - size / 2, y: y - size / 2, width: size, height: size)
            description = "(\(Int(x)),\(Int(y)))"
        } else {
            return failure("point needs a ref, or x and y.")
        }
        let pointer = AssistantPointer(target: target, label: label, emphasis: emphasis)
        guard let display = AssistantContext.current.displays.first(where: { $0.rect.contains(pointer.tip) }) else {
            return failure("\(description) isn't on any display. context lists the displays.")
        }
        self.pointer = pointer
        return text("Pointing at \(description) on display \(display.id).")
    }

    private func waitForClick(_ arguments: [String: Value]?) async -> CallTool.Result {
        guard Permissions.hasAccessibility else { return failure(accessibilityMissing) }
        let seconds = min(
            max(arguments.number("timeout") ?? Self.defaultClickTimeout, Self.clickTimeoutRange.lowerBound),
            Self.clickTimeoutRange.upperBound)
        var target: UIElement?
        if let ref = arguments.string("ref") {
            guard let element = await currentElement(ref) else { return failure(unknownRef(ref)) }
            target = element
        }
        let targetFrame = target?.frame ?? pointer?.target
        guard let click = await clickWaiter.nextClick(within: seconds) else {
            return text("No click within \(Int(seconds)) s.")
        }
        let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
        let location = DisplayCoordinates.topLeftPoint(click.location, primaryHeight: primaryHeight)
        let registry = registry
        let clicked = await Task.detached { AccessibilityReader.element(at: location, registry: registry) }.value
        var report =
            "The user \(click.button == .left ? "left" : "right")-clicked at (\(Int(location.x)),\(Int(location.y)))"
        if let clicked { report += " on \(UITreeRenderer.line(for: clicked))" }
        report += "."
        if let targetFrame {
            report += targetFrame.contains(location) ? " That hit the target." : " That missed the target."
        }
        return text(report)
    }

    private func currentElement(_ ref: String) async -> UIElement? {
        guard let handle = registry.handle(for: ref) else { return nil }
        return await Task.detached { AccessibilityReader.current(handle, ref: ref) }.value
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
            "It can read the controls of your apps, take screenshots, point at things on screen and see where you click while assistant mode is on. You can change this anytime in Settings → Assistant."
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
