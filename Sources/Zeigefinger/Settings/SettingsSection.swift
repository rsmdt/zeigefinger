import Observation
import SwiftUI

enum SettingsSection: Hashable {
    case general
    case feature(Feature)
    case assistant

    var title: String {
        switch self {
        case .general: "General"
        case .feature(let feature): feature.title
        case .assistant: "Assistant"
        }
    }

    var systemImage: String {
        switch self {
        case .general: "gearshape.fill"
        case .feature(let feature): feature.systemImage
        case .assistant: "sparkles"
        }
    }

    var tint: Color {
        switch self {
        case .general: .gray
        case .feature(let feature): feature.tint
        case .assistant: .purple
        }
    }
}

extension Feature {
    var systemImage: String {
        switch self {
        case .highlight: "cursorarrow.rays"
        case .ripple: "dot.radiowaves.left.and.right"
        case .spotlight: "circle.dashed"
        case .zoom: "plus.magnifyingglass"
        case .webcam: "web.camera.fill"
        }
    }

    var tint: Color {
        switch self {
        case .highlight: .yellow
        case .ripple: .blue
        case .spotlight: .indigo
        case .zoom: .teal
        case .webcam: .pink
        }
    }
}

@MainActor
@Observable
final class SettingsNavigation {
    var section: SettingsSection? = .general
    var isConfirmingResetAll = false
}
