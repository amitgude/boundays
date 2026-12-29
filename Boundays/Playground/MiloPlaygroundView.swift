import SwiftUI

/// Dev screen for exercising Milo's states, the design system, and feedback.
struct MiloPlaygroundView: View {
    @State private var mood: MiloMood = MiloMood(rawValue: UserDefaults.standard.string(forKey: "mood") ?? "") ?? .idle  // `-mood <name>` launch arg for screenshots
    @State private var lineIndex = 0
    @State private var soundOn = Feedback.soundEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let lines: [MiloMood: [String]] = [
        .idle: ["Hi, I'm Milo. I'll count your days so you don't have to.", "Ready when you are."],
        .calm: ["Plenty of room. Breathe.", "You're well inside the lines."],
        .concerned: ["Hmm. That's getting close to the limit.", "I'd keep an eye on this one."],
        .celebrating: ["Back under the line. Nicely done!", "A whole new window. Fresh days!"],
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                header
                stage
                moodPicker
                buttonsCard
                feedbackCard
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
        .background(ScreenBackground())
        .scrollBounceBehavior(.basedOnSize)
    }

    private var header: some View {
        VStack(spacing: 4) {
            Text("Milo playground").dbFont(.title).foregroundStyle(Palette.ink)
            Text("Reduce Motion is \(reduceMotion ? "on" : "off")")
                .dbFont(.caption).foregroundStyle(Palette.mutedInk)
        }
    }

    private var stage: some View {
        VStack(spacing: 8) {
            SpeechBubble(text: currentLine)
            MiloView(mood: mood, size: 220)
        }
        .animation(Motion.respecting(reduceMotion), value: mood)
        .frame(maxWidth: .infinity)
        .chunkyCard(padding: 20)
    }

    private var currentLine: String {
        let options = lines[mood] ?? [""]
        return options[lineIndex % options.count]
    }

    private var moodPicker: some View {
        HStack(spacing: 8) {
            ForEach(MiloMood.allCases) { m in
                Button {
                    Feedback.selection.play()
                    lineIndex += 1
                    withAnimation(Motion.respecting(reduceMotion)) { mood = m }
                    if m == .celebrating { Feedback.celebrate.play() }
                    if m == .concerned { Feedback.warning.play() }
                } label: {
                    Text(m.title)
                        .dbFont(.callout)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity)
                        .foregroundStyle(mood == m ? .white : Palette.ink)
                        .background(Capsule().fill(mood == m ? Palette.sky : Palette.surface))
                        .overlay(Capsule().strokeBorder(Palette.hairline, lineWidth: mood == m ? 0 : 2))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(mood == m ? .isSelected : [])
            }
        }
    }

    private var buttonsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Buttons").dbFont(.headline).foregroundStyle(Palette.ink)
            Button("Start free trial") {}.buttonStyle(.chunky(.primary))
            Button("Add trip") {}.buttonStyle(.chunky(.accent))
            Button("Continue free") {}.buttonStyle(.chunky(.secondary))
            Button("Restore purchases") {}.buttonStyle(.chunky(.quiet))
            HStack { Pill(text: "42 days left"); Pill(text: "7 days left", kind: .warn); Pill(text: "Over limit", kind: .danger); Pill(text: "9 countries", kind: .info) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .chunkyCard(padding: 20)
    }

    private var feedbackCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Feedback (haptics + sound)").dbFont(.headline).foregroundStyle(Palette.ink)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], spacing: 8) {
                feedbackButton("Tap", .tap)
                feedbackButton("Select", .selection)
                feedbackButton("Success", .success)
                feedbackButton("Warning", .warning)
                feedbackButton("Error", .error)
                feedbackButton("Celebrate", .celebrate)
            }
            Toggle("Sounds", isOn: $soundOn)
                .dbFont(.callout)
                .tint(Palette.sky)
                .onChange(of: soundOn) { _, new in Feedback.soundEnabled = new; Feedback.selection.play() }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .chunkyCard(padding: 20)
    }

    private func feedbackButton(_ title: String, _ feedback: Feedback) -> some View {
        Button(title) { feedback.play() }
            .dbFont(.caption)
            .buttonStyle(.bordered)
            .tint(Palette.sky)
    }
}

#Preview { MiloPlaygroundView() }
