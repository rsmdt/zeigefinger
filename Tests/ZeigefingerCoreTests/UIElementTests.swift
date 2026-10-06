import CoreGraphics
import Testing
@testable import ZeigefingerCore

private func element(
    _ role: String, _ title: String? = nil, ref: String = "", subrole: String? = nil, value: String? = nil,
    frame: CGRect? = CGRect(x: 10, y: 20, width: 80, height: 22), isEnabled: Bool = true, actions: [String] = [],
    children: [UIElement] = []
) -> UIElement {
    UIElement(
        ref: ref, role: role, subrole: subrole, title: title, value: value, frame: frame, isEnabled: isEnabled,
        actions: actions, children: children)
}

private let firewallWindow = element(
    "AXWindow", "Network", ref: "e1",
    children: [
        element(
            "AXGroup", ref: "e2",
            children: [
                element("AXStaticText", ref: "e3", value: "Firewall is off"),
                element("AXCheckBox", "Firewall", ref: "e4", subrole: "AXSwitch", value: "0"),
                element("AXButton", "Options…", ref: "e5", isEnabled: false),
                element("AXTextField", "Password", ref: "e6", subrole: "AXSecureTextField", value: "hunter2"),
            ]),
        element(
            "AXRow", ref: "e7", children: [element("AXCell", children: [element("AXStaticText", value: "Wi-Fi")])]),
    ])

@Test func roleNamesReadAsWords() {
    #expect(element("AXPopUpButton").roleName == "pop up button")
    #expect(element("AXCheckBox", subrole: "AXSwitch").roleName == "switch")
    #expect(element("AXTextField", subrole: "AXSecureTextField").roleName == "secure text field")
    #expect(element("AXButton").roleName == "button")
}

@Test func interactiveElementsAreRecognizedByRoleOrAction() {
    #expect(element("AXButton").isInteractive)
    #expect(element("AXGroup", actions: ["AXPress"]).isInteractive)
    #expect(!element("AXGroup", actions: ["AXShowMenu"]).isInteractive)
    #expect(!element("AXStaticText").isInteractive)
}

@Test func unlabeledRowsTakeTheirNameFromTheirText() {
    #expect(firewallWindow.children[1].name == "Wi-Fi")
}

@Test func interactiveRenderingListsControlsUnderTheirWindow() {
    let text = UITreeRenderer.render([firewallWindow], filter: .interactive, maxCharacters: 10_000)
    #expect(
        text == """
            window "Network" [e1] (10,20 80×22)
              switch "Firewall" [e4] (10,20 80×22) off
              button "Options…" [e5] (10,20 80×22) disabled
              secure text field "Password" [e6] (10,20 80×22) value hidden
              row "Wi-Fi" [e7] (10,20 80×22)
            """)
}

@Test func fullRenderingSkipsUnnamedContainersAndKeepsText() {
    let text = UITreeRenderer.render([firewallWindow], filter: .all, maxCharacters: 10_000)
    #expect(text.contains("  text \"Firewall is off\" [e3]"))
    #expect(!text.contains("group"))
    #expect(!text.contains("hunter2"))
}

@Test func secureValuesAreNeverRendered() {
    for filter in [UITreeFilter.all, .interactive] {
        #expect(!UITreeRenderer.render([firewallWindow], filter: filter, maxCharacters: 10_000).contains("hunter2"))
    }
}

@Test func renderingIsTruncatedWithANote() {
    let text = UITreeRenderer.render([firewallWindow], filter: .interactive, maxCharacters: 80)
    #expect(text.hasPrefix("window \"Network\""))
    #expect(text.contains("truncated"))
    #expect(!text.contains("[e7]"))
}

@Test func findRanksLabelMatchesAndRespectsRoleWords() {
    let matches = UIElementSearch.find("firewall switch", in: [firewallWindow])
    #expect(matches.first?.ref == "e4")
    #expect(UIElementSearch.find("wifi", in: [firewallWindow]).isEmpty)
    #expect(UIElementSearch.find("wi-fi row", in: [firewallWindow]).first?.ref == "e7")
}

@Test func findIgnoresRoleWordsAloneAndCapsResults() {
    #expect(UIElementSearch.find("button", in: [firewallWindow]).map(\.ref) == ["e5"])
    let many = element("AXWindow", children: (0..<30).map { element("AXButton", "Save \($0)", ref: "b\($0)") })
    #expect(UIElementSearch.find("save", in: [many]).count == UIElementSearch.maximumMatches)
}

@Test func findNeverMatchesSecureValues() {
    #expect(UIElementSearch.find("hunter2", in: [firewallWindow]).isEmpty)
}

@Test func windowButtonsAreNamedBySubrole() {
    #expect(element("AXButton", subrole: "AXCloseButton").roleName == "close button")
    #expect(element("AXButton", subrole: "AXFullScreenButton").roleName == "full screen button")
}

@Test func zeroSizedElementsAreMarkedOffscreen() {
    let hidden = element("AXButton", "Privacy & Security", ref: "e9", frame: CGRect(x: 0, y: 982, width: 0, height: 0))
    #expect(UITreeRenderer.line(for: hidden) == "button \"Privacy & Security\" [e9] offscreen")
}

@Test func interactiveRenderingSkipsUnnamedWrappersAndEmptyElements() {
    let window = element(
        "AXWindow", "Network", ref: "w",
        children: [
            element("AXRow", ref: "r1", children: [element("AXButton", "Wi-Fi", ref: "b1")]),
            element("AXRow", ref: "r2", frame: CGRect(x: 0, y: 0, width: 232, height: 0)),
            element("AXButton", ref: "b2", frame: CGRect(x: 0, y: 0, width: 0, height: 0)),
            element("AXButton", ref: "b3"),
        ])
    let text = UITreeRenderer.render([window], filter: .interactive, maxCharacters: 10_000)
    #expect(text.contains("[b1]"))
    #expect(text.contains("[b3]"))
    #expect(!text.contains("[r1]"))
    #expect(!text.contains("[r2]"))
    #expect(!text.contains("[b2]"))
}
