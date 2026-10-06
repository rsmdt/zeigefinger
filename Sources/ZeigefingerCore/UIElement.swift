import CoreGraphics

public struct UIElement: Equatable, Sendable {
    static let interactiveRoles: Set<String> = [
        "AXButton", "AXCheckBox", "AXRadioButton", "AXTextField", "AXTextArea", "AXSecureTextField",
        "AXPopUpButton", "AXMenuButton", "AXComboBox", "AXSlider", "AXLink", "AXMenuItem", "AXMenuBarItem",
        "AXDisclosureTriangle", "AXIncrementor", "AXColorWell", "AXTab", "AXRow",
    ]
    static let interactiveActions: Set<String> = ["AXPress", "AXPick", "AXConfirm", "AXIncrement"]
    static let toggleRoles: Set<String> = ["AXCheckBox", "AXRadioButton"]
    static let namedSubroles: [String: String] = [
        "AXSwitch": "switch", "AXSecureTextField": "secure text field", "AXSearchField": "search field",
        "AXCloseButton": "close button", "AXMinimizeButton": "minimize button", "AXZoomButton": "zoom button",
        "AXFullScreenButton": "full screen button",
    ]

    public var ref: String
    public var role: String
    public var subrole: String?
    public var title: String?
    public var label: String?
    public var value: String?
    public var frame: CGRect?
    public var isEnabled: Bool
    public var isFocused: Bool
    public var actions: [String]
    public var children: [UIElement]

    public init(
        ref: String = "", role: String, subrole: String? = nil, title: String? = nil, label: String? = nil,
        value: String? = nil, frame: CGRect? = nil, isEnabled: Bool = true, isFocused: Bool = false,
        actions: [String] = [], children: [UIElement] = []
    ) {
        self.ref = ref
        self.role = role
        self.subrole = subrole
        self.title = title
        self.label = label
        self.value = value
        self.frame = frame
        self.isEnabled = isEnabled
        self.isFocused = isFocused
        self.actions = actions
        self.children = children
    }

    public var isSecure: Bool {
        role == "AXSecureTextField" || subrole == "AXSecureTextField"
    }

    public var isInteractive: Bool {
        Self.interactiveRoles.contains(role) || actions.contains { Self.interactiveActions.contains($0) }
    }

    public var isOffscreen: Bool {
        guard let frame else { return false }
        return frame.width == 0 || frame.height == 0
    }

    var isListedAsControl: Bool {
        guard isInteractive else { return false }
        return name != nil || !(isOffscreen || hasNamedControlInside)
    }

    var hasNamedControlInside: Bool {
        children.contains { child in (child.isInteractive && child.name != nil) || child.hasNamedControlInside }
    }

    var isText: Bool {
        role == "AXStaticText"
    }

    var isToggle: Bool {
        Self.toggleRoles.contains(role)
    }

    public var roleName: String {
        if let subrole, let name = Self.namedSubroles[subrole] { return name }
        if isText { return "text" }
        let words = role.dropFirst(role.hasPrefix("AX") ? 2 : 0).reduce(into: "") { result, character in
            if character.isUppercase, !result.isEmpty { result.append(" ") }
            result.append(character)
        }
        return words.lowercased()
    }

    public var name: String? {
        if isText { return value.nonEmpty }
        return title.nonEmpty ?? label.nonEmpty ?? (isInteractive ? descendantText.nonEmpty : nil)
    }

    var searchableValue: String? {
        isSecure || isText ? nil : value.nonEmpty
    }

    var descendantText: String {
        children.flatMap { child in child.isText ? [child.value ?? ""] : [child.descendantText] }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    func forEachDescendant(_ body: (UIElement) -> Void) {
        for child in children {
            body(child)
            child.forEachDescendant(body)
        }
    }
}

extension String? {
    fileprivate var nonEmpty: String? {
        guard let self, !self.isEmpty else { return nil }
        return self
    }
}

extension String {
    fileprivate var nonEmpty: String? {
        isEmpty ? nil : self
    }
}
