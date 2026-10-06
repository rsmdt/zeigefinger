import Darwin
import Foundation
import MCP
import System
import ZeigefingerCore

@MainActor
final class AssistantServer {
    private let controller: AssistantController
    private var listener: Int32 = -1
    private var path: String?

    init(controller: AssistantController) {
        self.controller = controller
    }

    func start() {
        guard let path = UnixSocket.assistantPath else { return }
        let directory = (path as NSString).deletingLastPathComponent
        try? FileManager.default.createDirectory(
            atPath: directory, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        if let running = UnixSocket.connect(to: path) {
            close(running)
            return
        }
        unlink(path)
        let listener = socket(AF_UNIX, SOCK_STREAM, 0)
        guard listener >= 0 else { return }
        let bound = UnixSocket.withAddress(path) { bind(listener, $0, $1) }
        guard bound == 0, chmod(path, 0o600) == 0, listen(listener, 8) == 0 else {
            close(listener)
            return
        }
        self.listener = listener
        self.path = path
        let controller = controller
        Thread.detachNewThread {
            Self.acceptConnections(on: listener, controller: controller)
        }
    }

    func stop() {
        guard listener >= 0 else { return }
        close(listener)
        listener = -1
        if let path { unlink(path) }
    }

    private nonisolated static func acceptConnections(on listener: Int32, controller: AssistantController) {
        while true {
            let connection = accept(listener, nil, nil)
            guard connection >= 0 else { return }
            guard PeerCode.isOwnApp(connectedTo: connection) else {
                close(connection)
                continue
            }
            Task { await serve(connection, controller: controller) }
        }
    }

    private nonisolated static func serve(_ connection: Int32, controller: AssistantController) async {
        let assistant = ConnectedAssistant()
        let descriptor = FileDescriptor(rawValue: connection)
        let server = Server(
            name: AppInfo.name, version: AppInfo.version, capabilities: .init(tools: .init(listChanged: false)))
        await server.withMethodHandler(ListTools.self) { _ in
            .init(tools: AssistantTool.allCases.map(\.definition))
        }
        await server.withMethodHandler(CallTool.self) { params in
            await controller.call(params.name, arguments: params.arguments, from: await assistant.name)
        }
        do {
            try await server.start(transport: StdioTransport(input: descriptor, output: descriptor)) { info, _ in
                await assistant.identify(as: info.name)
                await controller.connect(info.name)
            }
            await server.waitUntilCompleted()
        } catch {}
        if let name = await assistant.name {
            await controller.disconnect(name)
        }
        close(connection)
    }
}

private actor ConnectedAssistant {
    private(set) var name: String?

    func identify(as name: String) {
        self.name = name
    }
}
