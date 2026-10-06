public enum AssistantSocket {
    static let maximumPathLength = 103

    public static func path(temporaryDirectory: String, bundleID: String) -> String? {
        let directory = temporaryDirectory.hasSuffix("/") ? temporaryDirectory : temporaryDirectory + "/"
        let path = directory + bundleID + "/mcp.sock"
        return path.utf8.count <= maximumPathLength ? path : nil
    }
}
