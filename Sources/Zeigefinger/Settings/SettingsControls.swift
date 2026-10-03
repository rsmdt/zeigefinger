import SwiftUI

struct SidebarRow: View {
    let section: SettingsSection

    var body: some View {
        Label {
            Text(section.title)
        } icon: {
            Image(systemName: section.systemImage)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(section.tint.gradient, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .tag(section)
    }
}

struct FeatureToggle: View {
    let feature: Feature
    let detail: String
    @Binding var isOn: Bool

    init(_ feature: Feature, detail: String, isOn: Binding<Bool>) {
        self.feature = feature
        self.detail = detail
        _isOn = isOn
    }

    var body: some View {
        Toggle(isOn: $isOn) {
            Text(feature.enableTitle)
            Text(detail)
        }
        .toggleStyle(.switch)
    }
}

struct ResettableSection<Content: View>: View {
    let title: String
    let reset: () -> Void
    @ViewBuilder let content: Content

    init(_ title: String, reset: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.title = title
        self.reset = reset
        self.content = content()
    }

    var body: some View {
        Section {
            content
        } header: {
            ResettableHeader(title, reset: reset)
        }
    }
}

struct ResettableHeader: View {
    let title: String
    let reset: () -> Void

    init(_ title: String, reset: @escaping () -> Void) {
        self.title = title
        self.reset = reset
    }

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Button("Reset", action: reset)
                .buttonStyle(.link)
                .controlSize(.small)
        }
    }
}

struct SliderRow: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>

    init(_ title: String, value: Binding<Double>, in range: ClosedRange<Double>) {
        self.title = title
        _value = value
        self.range = range
    }

    var body: some View {
        LabeledContent(title) {
            Slider(value: $value, in: range)
                .frame(width: 220)
        }
    }
}
