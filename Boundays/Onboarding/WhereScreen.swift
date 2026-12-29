import SwiftUI

struct WhereScreen: View {
    @Bindable var model: OnboardingModel
    var advance: () -> Void

    @State private var showingPicker = false

    var body: some View {
        OnboardingScaffold(progress: 0.5, ctaTitle: "That's me →", ctaAction: advance) {
            VStack(alignment: .leading, spacing: 0) {
                MiloSays(mood: .calm, text: "Where are you right now?")
                    .rise(0)
                FlowLayout {
                    ForEach(WhereChoice.quick) { choice in
                        ChoiceChip(title: choice.title, selected: !model.usesOtherCountry && model.countryCode == choice.code) {
                            Feedback.selection.play()
                            withAnimation(Motion.bouncy) { model.chooseQuick(choice.code) }
                        }
                    }
                    ChoiceChip(title: model.usesOtherCountry ? "\(Country.flag(model.countryCode)) \(Country.name(model.countryCode))" : "🌍 Somewhere else",
                               selected: model.usesOtherCountry) {
                        Feedback.selection.play()
                        showingPicker = true
                    }
                }
                .padding(.top, 14)
                .rise(1)

                SpeechBubble(text: "And you arrived…")
                    .padding(.top, 26)
                    .rise(2)
                FlowLayout {
                    ForEach(SinceBucket.allCases, id: \.self) { bucket in
                        ChoiceChip(title: bucket.title, selected: model.since == bucket) {
                            Feedback.selection.play()
                            withAnimation(Motion.bouncy) { model.since = bucket }
                        }
                    }
                }
                .padding(.top, 14)
                .rise(3)
            }
        }
        .sheet(isPresented: $showingPicker) {
            CountryPicker(selected: model.countryCode) { code in
                withAnimation(Motion.bouncy) { model.chooseOther(code) }
            }
        }
    }
}

/// Searchable country list, used for "Somewhere else" and the trip form.
struct CountryPicker: View {
    var selected: String?
    var onPick: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var recents = RecentCountries.load()

    private func row(_ code: String) -> some View {
        Button {
            Feedback.selection.play()
            RecentCountries.remember(code)
            onPick(code)
            dismiss()
        } label: {
            HStack {
                Text("\(Country.flag(code))  \(Country.name(code))").dbFont(.body).foregroundStyle(Palette.ink)
                Spacer()
                if code == selected { Image(systemName: "checkmark").foregroundStyle(Palette.sky).accessibilityHidden(true) }
            }
            .contentShape(Rectangle())
        }
    }

    private var results: [(code: String, name: String)] {
        query.isEmpty ? Country.all : Country.all.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            List {
                if query.isEmpty {
                    if !recents.isEmpty { Section("Recent") { ForEach(recents, id: \.self) { row($0) } } }
                    Section("Popular") { ForEach(RecentCountries.popular.filter { !recents.contains($0) }, id: \.self) { row($0) } }
                    Section("All countries") { ForEach(results, id: \.code) { row($0.code) } }
                } else if results.isEmpty {
                    ContentUnavailableView.search(text: query)
                } else {
                    ForEach(results, id: \.code) { row($0.code) }
                }
            }
            .searchable(text: $query, prompt: "Search countries")
            .navigationTitle("Country")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        .presentationDetents([.large])
    }
}
