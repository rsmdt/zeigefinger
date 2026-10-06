import CoreGraphics
import Foundation

public enum UITreeFilter: String, Sendable {
    case interactive
    case all
}

public enum UITreeRenderer {
    static let maximumValueLength = 100

    public static func render(_ roots: [UIElement], filter: UITreeFilter, maxCharacters: Int) -> String {
        var lines: [String] = []
        for root in roots {
            lines.append(line(for: root, depth: 0))
            switch filter {
            case .interactive:
                root.forEachDescendant { element in
                    if element.isListedAsControl { lines.append(line(for: element, depth: 1)) }
                }
            case .all:
                appendVisibleChildren(of: root, depth: 1, to: &lines)
            }
        }
        return truncated(lines, maxCharacters: maxCharacters)
    }

    public static func line(for element: UIElement, depth: Int = 0) -> String {
        var line = String(repeating: "  ", count: depth) + element.roleName
        if let name = element.name { line += " \"\(name)\"" }
        if !element.ref.isEmpty { line += " [\(element.ref)]" }
        if element.isOffscreen {
            line += " offscreen"
        } else if let frame = element.frame {
            line +=
                " (\(Int(frame.minX.rounded())),\(Int(frame.minY.rounded())) \(Int(frame.width.rounded()))×\(Int(frame.height.rounded())))"
        }
        if element.isSecure {
            line += " value hidden"
        } else if element.isToggle, let value = element.value {
            line += value == "1" ? " on" : " off"
        } else if let value = element.searchableValue {
            line += " value \"\(value.prefix(maximumValueLength))\""
        }
        if !element.isEnabled { line += " disabled" }
        if element.isFocused { line += " focused" }
        return line
    }

    private static func appendVisibleChildren(of element: UIElement, depth: Int, to lines: inout [String]) {
        for child in element.children {
            if child.name != nil || child.isInteractive {
                lines.append(line(for: child, depth: depth))
                appendVisibleChildren(of: child, depth: depth + 1, to: &lines)
            } else {
                appendVisibleChildren(of: child, depth: depth, to: &lines)
            }
        }
    }

    private static func truncated(_ lines: [String], maxCharacters: Int) -> String {
        var kept: [String] = []
        var length = 0
        for line in lines {
            let added = line.count + (kept.isEmpty ? 0 : 1)
            guard length + added <= maxCharacters else {
                kept.append(
                    "… truncated: \(lines.count - kept.count) more lines. Read a subtree by its ref or lower the depth."
                )
                break
            }
            kept.append(line)
            length += added
        }
        return kept.joined(separator: "\n")
    }
}
