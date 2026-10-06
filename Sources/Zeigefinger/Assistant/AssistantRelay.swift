import Darwin
import Foundation
import ZeigefingerCore

enum AssistantRelay {
    static let argument = "mcp"

    static func run() -> Never {
        guard let path = UnixSocket.assistantPath, let socket = connect(to: path) else {
            fail("\(AppInfo.name) isn't running. Open it, turn on assistant mode in its Settings, then reconnect.")
        }
        Thread.detachNewThread {
            pump(from: STDIN_FILENO, to: socket)
            shutdown(socket, SHUT_WR)
        }
        guard pump(from: socket, to: STDOUT_FILENO) > 0 else {
            fail(
                "\(AppInfo.name) refused the connection. Relaunch it from the same build, or run `just dev-cert` before rebuilding."
            )
        }
        exit(0)
    }

    private static func connect(to path: String) -> Int32? {
        let socket = Darwin.socket(AF_UNIX, SOCK_STREAM, 0)
        guard socket >= 0 else { return nil }
        let result = UnixSocket.withAddress(path) { Darwin.connect(socket, $0, $1) }
        guard result == 0 else {
            close(socket)
            return nil
        }
        return socket
    }

    @discardableResult
    private static func pump(from source: Int32, to destination: Int32) -> Int {
        var buffer = [UInt8](repeating: 0, count: 65_536)
        var total = 0
        while true {
            let count = read(source, &buffer, buffer.count)
            guard count > 0 else { return total }
            total += count
            var written = 0
            while written < count {
                let result = buffer[written..<count].withUnsafeBytes { write(destination, $0.baseAddress, $0.count) }
                guard result > 0 else { return total }
                written += result
            }
        }
    }

    private static func fail(_ message: String) -> Never {
        FileHandle.standardError.write(Data((message + "\n").utf8))
        exit(1)
    }
}
