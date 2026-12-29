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

    private var results: [(code: String, name: String)] {
        query.isEmpty ? Country.all : Country.all.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            List(results, id: \.code) { country in
                Button {
                    Feedback.selection.play()
                    onPick(country.code)
                    dismiss()
                } label: {
                    HStack {
                        Text("\(Country.flag(country.code))  \(country.name)").dbFont(.body).foregroundStyle(Palette.ink)
                        Spacer()
                        if country.code == selected { Image(systemName: "checkmark").foregroundStyle(Palette.sky) }
                    }
                    .contentShape(Rectangle())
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
