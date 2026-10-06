import MCP

enum AssistantTool: String, CaseIterable {
    case context

    var definition: Tool {
        switch self {
        case .context:
            Tool(
                name: rawValue,
                description:
                    "Lists the displays (frames in global top-left points, the coordinates other tools use) and the app in front.",
                inputSchema: .object(["type": "object", "properties": .object([:])])
            )
        }
    }
}
