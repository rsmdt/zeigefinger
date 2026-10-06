import MCP

enum AssistantTool: String, CaseIterable {
    case context
    case readUI = "read_ui"
    case find
    case screenshot
    case point
    case waitForClick = "wait_for_click"
    case clear

    private static let appArgument: Value = .object([
        "type": "string",
        "description":
            "Bundle ID, name or process ID of a running app, as listed by context. Defaults to the app in front, which is usually the terminal running the assistant.",
    ])

    var definition: Tool {
        switch self {
        case .context:
            Tool(
                name: rawValue,
                description:
                    "Lists the displays (frames in global top-left points, the coordinates every tool uses), the running apps and the app in front.",
                inputSchema: .object(["type": "object", "properties": .object([:])])
            )
        case .readUI:
            Tool(
                name: rawValue,
                description:
                    "Reads an app's windows through macOS Accessibility as an indented outline: role, name, [ref], (x,y w×h) in global top-left points, and state. Refs can be passed back to read a subtree. Password fields never show their value.",
                inputSchema: .object([
                    "type": "object",
                    "properties": .object([
                        "app": Self.appArgument,
                        "ref": .object([
                            "type": "string", "description": "Read only this element and its descendants.",
                        ]),
                        "x": .object([
                            "type": "number",
                            "description":
                                "With y: read only the element at this global top-left point, e.g. one seen in a screenshot, and name its app.",
                        ]),
                        "y": .object(["type": "number"]),
                        "filter": .object([
                            "type": "string", "enum": .array(["interactive", "all"]),
                            "description":
                                "interactive (default): controls only, listed under their window. all: the full tree, including text, without unnamed containers.",
                        ]),
                        "depth": .object([
                            "type": "integer",
                            "description": "Maximum depth below each window or the ref (default 25).",
                        ]),
                        "max_chars": .object([
                            "type": "integer", "description": "Maximum length of the outline (default 50000).",
                        ]),
                    ]),
                ])
            )
        case .find:
            Tool(
                name: rawValue,
                description:
                    "Finds up to 20 elements in an app by keywords, matched against their names and values. Role words like button, switch, field, row, tab or menu narrow the kind of element. Use plain keywords, not sentences.",
                inputSchema: .object([
                    "type": "object",
                    "properties": .object([
                        "query": .object(["type": "string", "description": "Keywords, e.g. \"firewall switch\"."]),
                        "app": Self.appArgument,
                    ]),
                    "required": .array(["query"]),
                ])
            )
        case .point:
            Tool(
                name: rawValue,
                description:
                    "Shows the user where something is: Zeigefinger's orange assistant pointer travels to an element (by ref) or a point, with an optional short label, and highlights it. It never moves the real mouse pointer or clicks; the user acts. The pointer stays until the next point or clear.",
                inputSchema: .object([
                    "type": "object",
                    "properties": .object([
                        "ref": .object(["type": "string", "description": "Element ref from read_ui or find."]),
                        "x": .object(["type": "number", "description": "Global top-left point, if no ref is given."]),
                        "y": .object(["type": "number"]),
                        "label": .object([
                            "type": "string",
                            "description": "A few words for the user, e.g. \"Click here to open Network\".",
                        ]),
                        "emphasis": .object([
                            "type": "string", "enum": .array(["highlight", "spotlight", "none"]),
                            "description":
                                "highlight (default): a pulsing ring around the element. spotlight: dims everything else. none: only the pointer.",
                        ]),
                    ]),
                ])
            )
        case .waitForClick:
            Tool(
                name: rawValue,
                description:
                    "Waits for the user's next mouse click and reports where it landed, the element under it (with a ref), and whether it hit the target: the given ref, or else the element currently pointed at. Use it to guide step by step.",
                inputSchema: .object([
                    "type": "object",
                    "properties": .object([
                        "ref": .object([
                            "type": "string", "description": "Target element; defaults to the pointed one.",
                        ]),
                        "timeout": .object([
                            "type": "number", "description": "Seconds to wait, 1 to 120 (default 30).",
                        ]),
                    ]),
                ])
            )
        case .clear:
            Tool(
                name: rawValue,
                description: "Removes the assistant pointer, its label and the highlight or spotlight.",
                inputSchema: .object(["type": "object", "properties": .object([:])])
            )
        case .screenshot:
            Tool(
                name: rawValue,
                description:
                    "Takes a JPEG screenshot of a display or a region, without Zeigefinger's own overlays and windows. The reply says how image pixels map to global points.",
                inputSchema: .object([
                    "type": "object",
                    "properties": .object([
                        "display": .object([
                            "type": "integer",
                            "description": "Display ID from context. Defaults to the primary display.",
                        ]),
                        "region": .object([
                            "type": "object",
                            "description": "Area in global top-left points; it must lie on one display.",
                            "properties": .object([
                                "x": .object(["type": "number"]), "y": .object(["type": "number"]),
                                "width": .object(["type": "number"]), "height": .object(["type": "number"]),
                            ]),
                            "required": .array(["x", "y", "width", "height"]),
                        ]),
                        "scale": .object([
                            "type": "number",
                            "description":
                                "Pixels per point, 0.1 to 2 (default 1). Use 2 to read small text in a region.",
                        ]),
                    ]),
                ])
            )
        }
    }
}

extension [String: Value]? {
    func string(_ key: String) -> String? {
        self?[key]?.stringValue ?? self?[key]?.intValue.map(String.init)
    }

    func number(_ key: String) -> Double? {
        self?[key]?.doubleValue ?? self?[key]?.intValue.map(Double.init)
    }

    func object(_ key: String) -> [String: Value]? {
        self?[key]?.objectValue
    }
}
