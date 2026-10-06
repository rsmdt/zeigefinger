import ApplicationServices
import Foundation
import ZeigefingerCore

enum AccessibilityReader {
    static let maximumElements = 3_000
    static let messagingTimeout: Float = 1
    private static let extrasMenuBarAttribute = "AXExtrasMenuBar"

    private static var systemWide: AXUIElement {
        let element = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(element, messagingTimeout)
        return element
    }

    private static let attributes: [String] = [
        kAXRoleAttribute, kAXSubroleAttribute, kAXTitleAttribute, kAXDescriptionAttribute, kAXPositionAttribute,
        kAXSizeAttribute, kAXEnabledAttribute, kAXFocusedAttribute, kAXChildrenAttribute,
    ]
    private static let rolesWithValues: Set<String> = [
        "AXStaticText", "AXTextField", "AXTextArea", "AXCheckBox", "AXRadioButton", "AXSlider", "AXComboBox",
        "AXPopUpButton", "AXIncrementor", "AXValueIndicator", "AXProgressIndicator", "AXLevelIndicator",
    ]

    static func roots(ofProcess processID: pid_t, depth: Int, registry: ElementRegistry) -> [UIElement] {
        let app = AXUIElementCreateApplication(processID)
        AXUIElementSetMessagingTimeout(app, messagingTimeout)
        let windows: [AXUIElement] = copy(kAXWindowsAttribute, of: app) ?? []
        let children: [AXUIElement] = copy(kAXChildrenAttribute, of: app) ?? []
        let extras: [AXUIElement] = (copy(extrasMenuBarAttribute, of: app) as AXUIElement?).map { [$0] } ?? []
        let roots = (windows + children + extras).reduce(into: [AXUIElement]()) { unique, element in
            if !unique.contains(element) { unique.append(element) }
        }
        var budget = maximumElements
        return roots.map { snapshot($0, depth: depth, budget: &budget, registry: registry) }
    }

    static func subtree(_ handle: AXHandle, depth: Int, registry: ElementRegistry) -> [UIElement] {
        var budget = maximumElements
        return [snapshot(handle.element, depth: depth, budget: &budget, registry: registry)]
    }

    static func current(_ handle: AXHandle, ref: String) -> UIElement {
        var budget = 1
        var element = snapshot(handle.element, depth: 0, budget: &budget, registry: nil)
        element.ref = ref
        return element
    }

    static func owner(ofElementAt point: CGPoint) -> pid_t? {
        var element: AXUIElement?
        guard
            AXUIElementCopyElementAtPosition(systemWide, Float(point.x), Float(point.y), &element)
                == .success, let element
        else { return nil }
        var processID: pid_t = 0
        return AXUIElementGetPid(element, &processID) == .success ? processID : nil
    }

    static func element(at point: CGPoint, registry: ElementRegistry) -> UIElement? {
        var element: AXUIElement?
        guard
            AXUIElementCopyElementAtPosition(systemWide, Float(point.x), Float(point.y), &element)
                == .success, let element
        else { return nil }
        var budget = 1
        return snapshot(element, depth: 0, budget: &budget, registry: registry)
    }

    private static func snapshot(_ element: AXUIElement, depth: Int, budget: inout Int, registry: ElementRegistry?)
        -> UIElement
    {
        budget -= 1
        var copied: CFArray?
        AXUIElementCopyMultipleAttributeValues(element, attributes as CFArray, [], &copied)
        let values = (copied as? [AnyObject] ?? []).map { isError($0) ? nil : $0 }
        func value(_ attribute: String) -> AnyObject? {
            guard let index = attributes.firstIndex(of: attribute), index < values.count else { return nil }
            return values[index]
        }
        let role = value(kAXRoleAttribute) as? String ?? "AXUnknown"
        let subrole = value(kAXSubroleAttribute) as? String
        var snapshot = UIElement(
            ref: registry?.register(element) ?? "", role: role, subrole: subrole,
            title: value(kAXTitleAttribute) as? String,
            label: value(kAXDescriptionAttribute) as? String,
            frame: frame(position: value(kAXPositionAttribute), size: value(kAXSizeAttribute)),
            isEnabled: (value(kAXEnabledAttribute) as? Bool) ?? true,
            isFocused: (value(kAXFocusedAttribute) as? Bool) ?? false,
            actions: actionNames(of: element))
        if rolesWithValues.contains(role), !snapshot.isSecure {
            snapshot.value = text(of: copy(kAXValueAttribute, of: element) as AnyObject?)
        }
        if depth > 0, !isClosedMenu(element, role: role), let children = value(kAXChildrenAttribute) as? [AXUIElement] {
            for child in children where budget > 0 {
                snapshot.children.append(self.snapshot(child, depth: depth - 1, budget: &budget, registry: registry))
            }
        }
        return snapshot
    }

    private static func isClosedMenu(_ element: AXUIElement, role: String) -> Bool {
        guard role == "AXMenuBarItem" else { return false }
        return (copy(kAXSelectedAttribute, of: element) as Bool?) != true
    }

    private static func copy<Value>(_ attribute: String, of element: AXUIElement) -> Value? {
        var value: AnyObject?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
        return value as? Value
    }

    private static func actionNames(of element: AXUIElement) -> [String] {
        var names: CFArray?
        guard AXUIElementCopyActionNames(element, &names) == .success else { return [] }
        return names as? [String] ?? []
    }

    private static func isError(_ value: AnyObject) -> Bool {
        CFGetTypeID(value) == AXValueGetTypeID() && AXValueGetType(value as! AXValue) == .axError
    }

    private static func frame(position: AnyObject?, size: AnyObject?) -> CGRect? {
        guard let position = axValue(position, type: .cgPoint), let size = axValue(size, type: .cgSize) else {
            return nil
        }
        var origin = CGPoint.zero
        var extent = CGSize.zero
        AXValueGetValue(position, .cgPoint, &origin)
        AXValueGetValue(size, .cgSize, &extent)
        return CGRect(origin: origin, size: extent)
    }

    private static func axValue(_ value: AnyObject?, type: AXValueType) -> AXValue? {
        guard let value, CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
        let axValue = value as! AXValue
        return AXValueGetType(axValue) == type ? axValue : nil
    }

    private static func text(of value: AnyObject?) -> String? {
        switch value {
        case let string as String: string
        case let number as NSNumber: number.stringValue
        default: nil
        }
    }
}
