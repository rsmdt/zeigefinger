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
    private static let sliderWidth: CGFloat = 220
    private static let valueWidth: CGFloat = 44
    private static let indentWidth: CGFloat = 20

    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double?
    let format: ((Double) -> String)?
    let isIndented: Bool

    init(
        _ title: String,
        value: Binding<Double>,
        in range: ClosedRange<Double>,
        step: Double? = nil,
        isIndented: Bool = false,
        format: ((Double) -> String)? = nil
    ) {
        self.title = title
        _value = value
        self.range = range
        self.step = step
        self.isIndented = isIndented
        self.format = format
    }

    var body: some View {
        LabeledContent {
            HStack {
                slider
                    .frame(width: Self.sliderWidth)
                if let format {
                    Text(format(value))
                        .monospacedDigit()
                        .frame(width: Self.valueWidth, alignment: .trailing)
                }
            }
        } label: {
            Text(title)
                .padding(.leading, isIndented ? Self.indentWidth : 0)
        }
    }

    @ViewBuilder
    private var slider: some View {
        if let step {
            Slider(value: $value, in: range, step: step)
        } else {
            Slider(value: $value, in: range)
        }
    }
}
