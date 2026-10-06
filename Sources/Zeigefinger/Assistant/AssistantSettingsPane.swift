import AppKit
import SwiftUI
import ZeigefingerCore

struct AssistantSettingsPane: View {
    @Bindable var store: SettingsStore
    let status: SystemStatus
    let assistant: AssistantController

    var body: some View {
        Form {
            Section {
                Toggle(isOn: $store.settings.assistantEnabled) {
                    Text("Enable assistant mode")
                    Text(
                        "Lets AI assistants such as Claude Code read the controls of your apps, take screenshots, point at things on screen and see where you click. Each assistant asks for your approval first."
                    )
                }
                .toggleStyle(.switch)
                .onChange(of: store.settings.assistantEnabled) { _, isEnabled in
                    if isEnabled { requestPermissions() }
                }
                ForEach([Permission.accessibility, .screenRecording], id: \.self) { permission in
                    PermissionRow(
                        title: permission.title,
                        detail: permission == .accessibility
                            ? "Reads the buttons, fields and text of your apps."
                            : "Takes screenshots, without \(AppInfo.name)'s own windows.",
                        state: status.state(of: permission),
                        settingsURL: permission.settingsURL,
                        allow: store.settings.assistantEnabled ? { requestPermissions() } : nil
                    )
                }
            }
            Section {
                LabeledContent {
                    Button("Copy") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(setupCommand, forType: .string)
                    }
                } label: {
                    Text("Run once in Terminal")
                    Text(setupCommand)
                        .font(.callout.monospaced())
                        .textSelection(.enabled)
                }
            } header: {
                Text("Connect Claude Code")
            }
            Section {
                if assistant.approvals.assistants.isEmpty {
                    Text("No assistant has connected yet.")
                        .foregroundStyle(.secondary)
                }
                ForEach(assistant.approvals.assistants, id: \.self) { name in
                    LabeledContent {
                        HStack {
                            Toggle(
                                "Allowed",
                                isOn: Binding(
                                    get: { assistant.approvals.isAllowed(name) },
                                    set: { assistant.setAllowed(name, $0) }
                                )
                            )
                            .labelsHidden()
                            .toggleStyle(.switch)
                            Button("Forget") { assistant.forget(name) }
                        }
                    } label: {
                        Text(name)
                        if assistant.connectedAssistants.contains(name) {
                            Text("Connected")
                        }
                    }
                }
            } header: {
                Text("Assistants")
            } footer: {
                Text("A forgotten assistant asks for approval again the next time it connects.")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func requestPermissions() {
        if status.accessibility != .allowed { status.requestAccessibility() }
        if status.screenRecording != .allowed { _ = status.requestScreenRecording() }
    }

    private var setupCommand: String {
        "claude mcp add --scope user zeigefinger -- \"\(Bundle.main.executablePath ?? AppInfo.name)\" \(AssistantRelay.argument)"
    }
}
