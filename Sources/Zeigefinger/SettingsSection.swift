import Observation
import SwiftUI

enum SettingsSection: String, CaseIterable, Identifiable {
    case general
    case cursor
    case ripple
    case spotlight
    case zoom
    case webcam

    var id: Self { self }

    var title: String {
        switch self {
        case .general: "General"
        case .cursor: Feature.highlight.title
        case .ripple: Feature.ripple.title
        case .spotlight: Feature.spotlight.title
        case .zoom: Feature.zoom.title
        case .webcam: Feature.webcam.title
        }
    }

    var systemImage: String {
        switch self {
        case .general: "gearshape.fill"
        case .cursor: "cursorarrow.rays"
        case .ripple: "dot.radiowaves.left.and.right"
        case .spotlight: "circle.dashed"
        case .zoom: "plus.magnifyingglass"
        case .webcam: "web.camera.fill"
        }
    }

    var tint: Color {
        switch self {
        case .general: .gray
        case .cursor: .yellow
        case .ripple: .blue
        case .spotlight: .indigo
        case .zoom: .teal
        case .webcam: .pink
        }
    }

    static let features: [SettingsSection] = [.cursor, .ripple, .spotlight, .zoom, .webcam]
}

@MainActor
@Observable
final class SettingsNavigation {
    var section: SettingsSection? = .general
}
