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

    var body: some View {
        LabeledContent {
            HStack(spacing: 10) {
                Label(state.title, systemImage: state.systemImage)
                    .foregroundStyle(state.color)
                PermissionActionButton(state: state, settingsURL: settingsURL)
            }
        } label: {
            Text(title)
            Text(detail)
        }
    }
}
