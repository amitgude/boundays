import SwiftUI

/// Milo the swallow, recreated as layered SwiftUI shapes so every part can animate.
/// Drawn in a 200x200 space and scaled to `size`.
struct MiloView: View {
    var mood: MiloMood = .idle
    var size: CGFloat = 200

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // Continuous-motion state (driven by tasks, independent of mood poses)
    @State private var bob: CGFloat = 0
    @State private var lift: CGFloat = 0
    @State private var squash: CGFloat = 0
    @State private var sway: Double = 0
    @State private var blinking = false

    private let canvas: CGFloat = 200
    private var outline: Color { Palette.Milo.outline }

    var body: some View {
        let pose = mood.pose
        ZStack {
            shadow
            bird(pose: pose)
                .scaleEffect(x: 1 + squash, y: 1 - squash, anchor: .bottom)
                .rotationEffect(.degrees(pose.tilt + sway), anchor: .bottom)
                .offset(y: bob + lift)
            sparkles(pose.sparkle)
        }
        .frame(width: canvas, height: canvas)
        .animation(Motion.respecting(reduceMotion, Motion.spring), value: mood)
        .scaleEffect(size / canvas)
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(mood.accessibilityLabel)
        .task(id: mood) { await runMotionLoop() }
        .task { await runBlinkLoop() }
    }

    // MARK: - Parts

    private var shadow: some View {
        Ellipse()
            .fill(Palette.Milo.outline.opacity(0.14))
            .frame(width: 96 * (1 + lift / 140), height: 9)
            .position(x: 100, y: 191)
    }

    private func bird(pose: MiloMood.Pose) -> some View {
        ZStack {
            tail
            feet
            body_
            wing(left: true, raise: pose.leftWing)
            wing(left: false, raise: pose.rightWing)
            head(pose: pose)
            scarf
        }
        .frame(width: canvas, height: canvas)
    }

    /// Two long forked streamers trailing to the lower left.
    private var tail: some View {
        ZStack {
            TailFeatherShape().fill(Palette.Milo.backShade)
                .overlay(TailFeatherShape().stroke(outline, lineWidth: 2.5))
                .frame(width: 92, height: 30)
                .position(x: 46, y: 168)
            TailFeatherShape().fill(Palette.Milo.back)
                .overlay(TailFeatherShape().stroke(outline, lineWidth: 2.5))
                .frame(width: 74, height: 28)
                .position(x: 56, y: 174)
        }
    }

    private var feet: some View {
        ZStack {
            foot.position(x: 80, y: 184)
            foot.position(x: 122, y: 184)
        }
    }

    private var foot: some View {
        ZStack {
            Ellipse().fill(Palette.Milo.foot).frame(width: 26, height: 10)
            Capsule().fill(Palette.Milo.foot).frame(width: 7, height: 12).rotationEffect(.degrees(-35)).offset(x: -11, y: 2)
            Capsule().fill(Palette.Milo.foot).frame(width: 7, height: 12).rotationEffect(.degrees(35)).offset(x: 11, y: 2)
        }
    }

    private var body_: some View {
        ZStack {
            Ellipse().fill(Palette.Milo.back)
                .overlay(Ellipse().stroke(outline, lineWidth: 3))
                .frame(width: 88, height: 112)
            Ellipse().fill(Palette.Milo.cream)
                .frame(width: 56, height: 90)
                .offset(x: 3, y: 8)
        }
        .rotationEffect(.degrees(-10))
        .position(x: 100, y: 130)
    }

    private func wing(left: Bool, raise: Double) -> some View {
        WingShape()
            .fill(Palette.Milo.back)
            .overlay(WingShape().stroke(outline, lineWidth: 3))
            .overlay(
                WingShape().fill(Palette.Milo.backShade.opacity(0.6))
                    .scaleEffect(x: 0.5, y: 0.7, anchor: .top)
                    .offset(x: left ? 2 : -2)
            )
            .frame(width: 34, height: 82)
            .scaleEffect(x: left ? 1 : -1)
            .rotationEffect(.degrees(raise * (left ? 1 : -1)), anchor: .top)
            .position(x: left ? 66 : 134, y: 148)
    }

    private func head(pose: MiloMood.Pose) -> some View {
        ZStack {
            Circle().fill(Palette.Milo.back)
                .overlay(Circle().stroke(outline, lineWidth: 3))
                .frame(width: 98, height: 98)
                .position(x: 100, y: 68)
            // Cream cheeks
            Ellipse().fill(Palette.Milo.cream).frame(width: 36, height: 32).position(x: 73, y: 86)
            Ellipse().fill(Palette.Milo.cream).frame(width: 36, height: 32).position(x: 127, y: 86)
            // Rust throat
            Ellipse().fill(Palette.Milo.throat).frame(width: 62, height: 44).position(x: 100, y: 100)
            eyes(pose: pose)
            brows(pose.worry)
            beak(open: pose.beakOpen)
        }
    }

    private func eyes(pose: MiloMood.Pose) -> some View {
        ZStack {
            ForEach([80.0, 120.0], id: \.self) { x in
                ZStack {
                    Circle().fill(.white).frame(width: 27, height: 27)
                        .overlay(Circle().stroke(outline.opacity(0.35), lineWidth: 1.5))
                    Circle().fill(Palette.Milo.eye)
                        .frame(width: 17 + 3 * pose.worry, height: 17 + 3 * pose.worry)
                        .offset(x: x < 100 ? 1 : -1, y: 1)
                    Circle().fill(.white).frame(width: 6, height: 6).offset(x: -2, y: -3)
                }
                .scaleEffect(y: blinking ? 0.08 : 1)
                .opacity(1 - pose.happyEyes)
                .position(x: x, y: 64)

                HappyEyeShape()
                    .stroke(Palette.Milo.eye, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                    .frame(width: 20, height: 8)
                    .opacity(pose.happyEyes)
                    .position(x: x, y: 64)
            }
        }
    }

    private func brows(_ worry: Double) -> some View {
        let lift = -4 * worry   // brows rise as worry grows
        return ZStack {
            BrowShape().stroke(outline.opacity(0.85), style: StrokeStyle(lineWidth: 3.2, lineCap: .round))
                .frame(width: 20, height: 9)
                .rotationEffect(.degrees(-12 * worry))
                .position(x: 80, y: 47 + lift)
            BrowShape().stroke(outline.opacity(0.85), style: StrokeStyle(lineWidth: 3.2, lineCap: .round))
                .frame(width: 20, height: 9)
                .scaleEffect(x: -1)
                .rotationEffect(.degrees(12 * worry))
                .position(x: 120, y: 47 + lift)
        }
        .opacity(worry)
    }

    private func beak(open: Double) -> some View {
        ZStack {
            // Open mouth interior
            Ellipse().fill(Color(hex: 0xE2603A))
                .frame(width: 12, height: 14 * open)
                .position(x: 100, y: 92 + 3 * open)
                .opacity(open)
            BeakShape().fill(Palette.Milo.beak)
                .frame(width: 22, height: 14)
                .position(x: 100, y: 82)
        }
    }

    /// Thin scarf wrapped at the neck, knotted on the right with one end trailing off to the side.
    private var scarf: some View {
        ZStack {
            ScarfTrailShape().fill(Palette.Milo.scarf)
                .overlay(ScarfTrailShape().stroke(Palette.Milo.scarfShade, lineWidth: 2))
                .frame(width: 36, height: 16)
                .rotationEffect(.degrees(Double(bob) * 2.5 + 38), anchor: .leading)
                .position(x: 142, y: 119)
            // back of the wrap, slightly higher, gives the sense of going around the neck
            Capsule().fill(Palette.Milo.scarfShade)
                .frame(width: 76, height: 10)
                .rotationEffect(.degrees(-3))
                .position(x: 100, y: 111)
            Capsule().fill(Palette.Milo.scarf)
                .overlay(Capsule().stroke(Palette.Milo.scarfShade, lineWidth: 2))
                .frame(width: 80, height: 13)
                .rotationEffect(.degrees(-3))
                .position(x: 100, y: 116)
            Circle().fill(Palette.Milo.scarf)
                .overlay(Circle().stroke(Palette.Milo.scarfShade, lineWidth: 2))
                .frame(width: 15, height: 15)
                .position(x: 122, y: 118)
        }
    }

    private func sparkles(_ amount: Double) -> some View {
        ZStack {
            SparkleShape().fill(Palette.amber).frame(width: 18, height: 18).position(x: 28, y: 36)
            SparkleShape().fill(Palette.sky).frame(width: 14, height: 14).position(x: 176, y: 30)
            Circle().fill(Palette.amber).frame(width: 6, height: 6).position(x: 22, y: 88)
            Circle().fill(Palette.sky).frame(width: 5, height: 5).position(x: 182, y: 80)
        }
        .scaleEffect(0.4 + 0.6 * amount)
        .opacity(amount)
    }

    // MARK: - Motion loops

    @MainActor
    private func resetMotion() {
        withAnimation(Motion.spring) { bob = 0; lift = 0; squash = 0; sway = 0 }
    }

    private func nap(_ seconds: Double) async {
        try? await Task.sleep(for: .seconds(seconds))
    }

    @MainActor
    private func runMotionLoop() async {
        resetMotion()
        guard !reduceMotion else { return }

        switch mood {
        case .idle, .calm:
            let amp: CGFloat = mood == .idle ? -4 : -2.5
            let dur = mood == .idle ? 1.2 : 1.9
            while !Task.isCancelled {
                withAnimation(.easeInOut(duration: dur)) { bob = amp }
                await nap(dur)
                withAnimation(.easeInOut(duration: dur)) { bob = 0 }
                await nap(dur)
            }
        case .concerned:
            while !Task.isCancelled {
                withAnimation(.easeInOut(duration: 1.1)) { sway = -1.8; bob = -1.5 }
                await nap(1.1)
                withAnimation(.easeInOut(duration: 1.1)) { sway = 1.2; bob = 0 }
                await nap(1.1)
            }
        case .celebrating:
            while !Task.isCancelled {
                withAnimation(.easeIn(duration: 0.14)) { squash = 0.14 }              // anticipate
                await nap(0.14)
                withAnimation(.spring(response: 0.32, dampingFraction: 0.6)) { squash = -0.1; lift = -30 } // launch + stretch
                await nap(0.3)
                withAnimation(.easeIn(duration: 0.2)) { lift = 0; squash = -0.04 }    // fall
                await nap(0.2)
                withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { squash = 0.12 } // land
                await nap(0.12)
                withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { squash = 0 }
                await nap(0.55)
            }
        }
    }

    @MainActor
    private func runBlinkLoop() async {
        guard !reduceMotion else { return }
        while !Task.isCancelled {
            await nap(Double.random(in: 2.2...4.6))
            withAnimation(.easeIn(duration: 0.07)) { blinking = true }
            await nap(0.1)
            withAnimation(.easeOut(duration: 0.1)) { blinking = false }
        }
    }
}

#Preview {
    HStack {
        ForEach(MiloMood.allCases) { MiloView(mood: $0, size: 90) }
    }
    .padding()
    .background(Palette.background)
}
