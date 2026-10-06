import Foundation

public enum UIElementSearch {
    public static let maximumMatches = 20

    static let rolesByWord: [String: Set<String>] = [
        "button": ["AXButton", "AXPopUpButton", "AXMenuButton"],
        "switch": ["AXSwitch"], "toggle": ["AXSwitch", "AXCheckBox"],
        "checkbox": ["AXCheckBox"], "check": ["AXCheckBox"],
        "field": ["AXTextField", "AXTextArea", "AXSearchField", "AXComboBox"],
        "input": ["AXTextField", "AXTextArea", "AXSearchField", "AXComboBox"],
        "textbox": ["AXTextField", "AXTextArea"],
        "link": ["AXLink"],
        "menu": ["AXMenuItem", "AXMenuBarItem", "AXMenuButton", "AXPopUpButton"],
        "popup": ["AXPopUpButton"], "dropdown": ["AXPopUpButton", "AXComboBox"],
        "tab": ["AXTab", "AXRadioButton"], "radio": ["AXRadioButton"],
        "slider": ["AXSlider"], "row": ["AXRow"], "item": ["AXRow", "AXMenuItem"],
        "text": ["AXStaticText"], "label": ["AXStaticText"], "window": ["AXWindow"],
    ]

    public static func find(_ query: String, in roots: [UIElement]) -> [UIElement] {
        let words = tokens(query)
        let roleWords = words.filter { rolesByWord[$0] != nil }
        let contentWords = words.filter { rolesByWord[$0] == nil }
        let roles = roleWords.reduce(into: Set<String>()) { $0.formUnion(rolesByWord[$1] ?? []) }
        var scored: [(element: UIElement, score: Int, order: Int)] = []
        var order = 0
        let visit: (UIElement) -> Void = { element in
            order += 1
            let matchesRole = roles.contains(element.role) || element.subrole.map(roles.contains) == true
            let nameTokens = Set(tokens(element.name ?? ""))
            let valueTokens = Set(tokens(element.searchableValue ?? ""))
            let nameMatches = contentWords.filter(nameTokens.contains).count
            let valueMatches = contentWords.filter(valueTokens.contains).count
            if contentWords.isEmpty {
                guard matchesRole else { return }
            } else {
                guard nameMatches + valueMatches > 0 else { return }
            }
            let score =
                nameMatches * 2 + valueMatches + (matchesRole ? 1 : 0) + (element.isInteractive ? 1 : 0)
            scored.append((element, score, order))
        }
        for root in roots {
            visit(root)
            root.forEachDescendant(visit)
        }
        return
            scored
            .sorted { $0.score != $1.score ? $0.score > $1.score : $0.order < $1.order }
            .prefix(maximumMatches)
            .map(\.element)
    }

    static func tokens(_ text: String) -> [String] {
        text.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
    }
}
