import Darwin
import Foundation
import ZeigefingerCore

enum UnixSocket {
    static var assistantPath: String? {
        var directory = [CChar](repeating: 0, count: Int(PATH_MAX))
        guard confstr(_CS_DARWIN_USER_TEMP_DIR, &directory, directory.count) > 0,
            let bundleID = Bundle.main.bundleIdentifier
        else { return nil }
        let directoryBytes = directory.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }
        return AssistantSocket.path(
            temporaryDirectory: String(decoding: directoryBytes, as: UTF8.self), bundleID: bundleID)
    }

    static func connect(to path: String) -> Int32? {
        let socket = Darwin.socket(AF_UNIX, SOCK_STREAM, 0)
        guard socket >= 0 else { return nil }
        let result = withAddress(path) { Darwin.connect(socket, $0, $1) }
        guard result == 0 else {
            close(socket)
            return nil
        }
        return socket
    }

    static func withAddress<Result>(_ path: String, _ body: (UnsafePointer<sockaddr>, socklen_t) -> Result) -> Result {
        var address = sockaddr_un()
        address.sun_family = sa_family_t(AF_UNIX)
        withUnsafeMutableBytes(of: &address.sun_path) { pathBytes in
            pathBytes.copyBytes(from: path.utf8.prefix(pathBytes.count - 1))
        }
        return withUnsafePointer(to: &address) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                body($0, socklen_t(MemoryLayout<sockaddr_un>.size))
            }
        }
    }
}
