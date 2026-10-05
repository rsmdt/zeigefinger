import AppKit
import SwiftUI
import ZeigefingerCore

struct FeatureDemo: View {
    let feature: Feature
    let settings: AppSettings

    var body: some View {
        TimelineView(.animation) { timeline in
            let phase = OnboardingDemo.phase(at: timeline.date.timeIntervalSinceReferenceDate)
            GeometryReader { geometry in
                scene(phase: phase, size: geometry.size)
            }
        }
        .frame(width: 400, height: 220)
        .clipShape(.rect(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.separator))
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func scene(phase: Double, size: CGSize) -> some View {
        switch feature {
        case .highlight:
            let pointer = OnboardingDemo.pointer(atPhase: phase).point(in: size)
            ZStack {
                MiniDesktop()
                HighlightMark(settings: settings.highlight).position(pointer)
                MiniPointer().position(pointer)
            }
        case .ripple:
            let pointer = OnboardingDemo.pointer(atPhase: phase).point(in: size)
            ZStack {
                MiniDesktop()
                ForEach(Array(OnboardingDemo.ripples(atPhase: phase).enumerated()), id: \.offset) { _, ripple in
                    RippleMark(ripple: ripple, settings: settings.ripple).position(ripple.position.point(in: size))
                }
                MiniPointer().position(pointer)
            }
        case .spotlight:
            let pointer = OnboardingDemo.pointer(atPhase: phase)
            ZStack {
                MiniDesktop()
                Rectangle()
                    .fill(.black.opacity(settings.spotlight.dim))
                    .mask {
                        RadialGradient(
                            colors: [.clear, .black], center: pointer.unitPoint, startRadius: 30, endRadius: 46)
                    }
                MiniPointer().position(pointer.point(in: size))
            }
        case .zoom:
            let pointer = OnboardingDemo.pointer(atPhase: phase)
            ZStack {
                if settings.zoom.usesLens {
                    MiniDesktop()
                    ZoomLens(pointer: pointer, size: size, settings: settings.zoom)
                } else {
                    MiniDesktop().scaleEffect(settings.zoom.level, anchor: pointer.unitPoint)
                }
                MiniPointer().position(pointer.point(in: size))
            }
        case .webcam:
            let frame = OnboardingDemo.webcam(atPhase: phase)
            ZStack {
                MiniDesktop()
                WebcamMark(shape: settings.webcam.shape).position(frame.bubble.point(in: size))
                MiniPointer().position(frame.pointer.point(in: size))
            }
        }
    }
}

extension DemoPoint {
    fileprivate func point(in size: CGSize) -> CGPoint {
        CGPoint(x: x * size.width, y: y * size.height)
    }

    fileprivate var unitPoint: UnitPoint {
        UnitPoint(x: x, y: y)
    }
}

private struct MiniDesktop: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [.indigo, .teal], startPoint: .topLeading, endPoint: .bottomTrailing)
            MiniWindow(lines: [0.9, 0.7, 0.8, 0.5, 0.85, 0.6, 0.75])
                .frame(width: 190, height: 120)
                .position(x: 125, y: 92)
            MiniWindow(lines: [0.6, 0.85, 0.4, 0.75, 0.55])
                .frame(width: 150, height: 96)
                .position(x: 290, y: 140)
        }
    }
}

private struct MiniWindow: View {
    let lines: [Double]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Circle().fill(.red)
                Circle().fill(.yellow)
                Circle().fill(.green)
            }
            .frame(height: 7)
            ForEach(Array(lines.enumerated()), id: \.offset) { _, width in
                GeometryReader { geometry in
                    Capsule()
                        .fill(width > 0.8 ? AnyShapeStyle(.blue.opacity(0.6)) : AnyShapeStyle(.gray.opacity(0.35)))
                        .frame(width: geometry.size.width * width)
                }
                .frame(height: 5)
            }
            Spacer(minLength: 0)
        }
        .padding(9)
        .background(.white, in: .rect(cornerRadius: 8))
        .shadow(color: .black.opacity(0.25), radius: 6, y: 3)
    }
}

private struct MiniPointer: View {
    var body: some View {
        Image(systemName: "cursorarrow")
            .font(.system(size: 20, weight: .bold))
            .foregroundStyle(.black)
            .shadow(color: .white, radius: 0.6)
            .shadow(color: .white, radius: 0.6)
            .offset(x: 5, y: 8)
    }
}

private struct HighlightMark: View {
    let settings: HighlightSettings

    var body: some View {
        let color = Color(nsColor: NSColor(settings.color)).opacity(settings.opacity)
        let shape = RoundedRectangle(cornerRadius: settings.shape == .circle ? 18 : 9)
        Group {
            if settings.isFilled {
                shape.fill(color)
            } else {
                shape.strokeBorder(color, lineWidth: 4)
            }
        }
        .frame(width: 36, height: 36)
    }
}

private struct RippleMark: View {
    let ripple: DemoRipple
    let settings: RippleSettings

    var body: some View {
        let color = ripple.isRightClick ? settings.rightColor : settings.leftColor
        Circle()
            .strokeBorder(Color(nsColor: NSColor(color)), lineWidth: 3)
            .frame(width: 8 + 40 * ripple.progress, height: 8 + 40 * ripple.progress)
            .opacity(1 - ripple.progress)
    }
}

private struct ZoomLens: View {
    let pointer: DemoPoint
    let size: CGSize
    let settings: ZoomSettings

    var body: some View {
        let lens = RoundedRectangle(cornerRadius: settings.lensShape == .circle ? 50 : 22)
        let center = pointer.point(in: size)
        ZStack {
            MiniDesktop()
                .scaleEffect(settings.level, anchor: pointer.unitPoint)
                .mask { lens.frame(width: 100, height: 100).position(center) }
            lens
                .strokeBorder(.white.opacity(0.8), lineWidth: 2)
                .overlay(lens.stroke(.black.opacity(0.25), lineWidth: 1))
                .frame(width: 100, height: 100)
                .shadow(color: .black.opacity(0.35), radius: 8, y: 4)
                .position(center)
        }
    }
}

private struct WebcamMark: View {
    let shape: BubbleShape

    var body: some View {
        let bubble = RoundedRectangle(cornerRadius: shape == .circle ? 30 : 14)
        Image(systemName: "person.fill")
            .font(.system(size: 30))
            .foregroundStyle(.white.opacity(0.85))
            .offset(y: 8)
            .frame(width: 60, height: 60)
            .background(LinearGradient(colors: [.orange, .pink], startPoint: .top, endPoint: .bottom))
            .clipShape(bubble)
            .overlay(bubble.strokeBorder(.white.opacity(0.7), lineWidth: 2))
            .shadow(color: .black.opacity(0.3), radius: 6, y: 3)
    }
}
