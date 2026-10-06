import SwiftUI
import ZeigefingerCore

extension PermissionState {
    var title: String {
        switch self {
        case .notAsked: "Not asked yet"
        case .allowed: "Allowed"
        case .denied: "Not allowed"
        case .relaunchNeeded: "Relaunch needed"
        }
    }

    var systemImage: String {
        switch self {
        case .notAsked: "circle.dashed"
        case .allowed: "checkmark.circle.fill"
        case .denied: "xmark.circle.fill"
        case .relaunchNeeded: "exclamationmark.triangle.fill"
        }
    }

    var color: Color {
        switch self {
        case .notAsked: .secondary
        case .allowed: .green
        case .denied: .red
        case .relaunchNeeded: .orange
        }
    }
}

struct PermissionActionButton: View {
    let state: PermissionState
    let settingsURL: URL

    var body: some View {
        switch state {
        case .denied:
            Button("Open Settings…") { NSWorkspace.shared.open(settingsURL) }
        case .relaunchNeeded:
            Button("Relaunch") { Permissions.relaunch() }
        case .allowed:
            Button("Manage…") { NSWorkspace.shared.open(settingsURL) }
        case .notAsked:
            EmptyView()
        }
    }
}

struct PermissionRow: View {
    let title: String
    let detail: String
    let state: PermissionState
    let settingsURL: URL
    var allow: (() -> Void)?

    var body: some View {
        LabeledContent {
            HStack(spacing: 10) {
                Label(state.title, systemImage: state.systemImage)
                    .foregroundStyle(state.color)
                if state == .notAsked, let allow {
                    Button("Allow…", action: allow)
                } else {
                    PermissionActionButton(state: state, settingsURL: settingsURL)
                }
            }
        } label: {
            Text(title)
            Text(detail)
        }
    }
}

struct FeatureProblemRow: View {
    let feature: Feature
    let status: SystemStatus

    var body: some View {
        if let problem = status.problems[feature] {
            LabeledContent {
                FeatureProblemAction(feature: feature, status: status)
            } label: {
                Text(problem)
                    .foregroundStyle(.red)
            }
        }
    }
}

struct FeatureProblemMenuItems: View {
    let feature: Feature
    let status: SystemStatus

    var body: some View {
        if let problem = status.problems[feature] {
            Text(problem)
            FeatureProblemAction(feature: feature, status: status)
        }
    }
}

private struct FeatureProblemAction: View {
    let feature: Feature
    let status: SystemStatus

    var body: some View {
        if let permission = feature.requiredPermission {
            PermissionActionButton(state: status.state(of: permission), settingsURL: permission.settingsURL)
        }
    }
}
