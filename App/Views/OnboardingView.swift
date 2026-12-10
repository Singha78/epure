import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var state: AppState
    @State private var step = 0
    @State private var favorites: [String] = Catalog.defaultFavoriteIDs
    @State private var distractions: [String] = ["instagram", "tiktok", "x"]

    private struct Intro {
        let italic: String
        let bold: String
        let text: String
        let symbol: String
    }

    private let intros: [Intro] = [
        Intro(italic: "Crée ton", bold: "téléphone minimaliste.",
              text: "Une simple liste de texte à la place des icônes. Pas de pastilles, pas de désordre.",
              symbol: "text.alignleft"),
        Intro(italic: "Bloque les", bold: "apps addictives.",
              text: "Épure interrompt les apps qui te distraient, en permanence ou selon un horaire.",
              symbol: "lock"),
        Intro(italic: "Mérite ton", bold: "temps d'écran.",
              text: "Pour déverrouiller : quelques respirations lentes ou une série de pompes.",
              symbol: "wind")
    ]

    private let lastStep = 5

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: "#111114"), Color(hex: "#2A2C4A"), Color(hex: "#5B5F9E")],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                ProgressView(value: Double(step), total: Double(lastStep))
                    .tint(.white)
                    .padding(.horizontal, 24)
                    .padding(.top, 12)

                Group {
                    switch step {
                    case 0, 1, 2:
                        introPage(intros[step])
                    case 3:
                        pickerPage(italic: "Tes apps", bold: "essentielles.",
                                   text: "Elles s'afficheront en texte sur ton accueil. 5 à 7, c'est idéal.",
                                   selection: $favorites)
                    case 4:
                        pickerPage(italic: "Tes", bold: "distractions.",
                                   text: "Elles seront verrouillées en permanence. Modifiable ensuite.",
                                   selection: $distractions)
                    default:
                        finalPage
                    }
                }
                .frame(maxHeight: .infinity)

                Button { next() } label: {
                    Text(step >= lastStep ? "Commencer" : "Continuer")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.white, in: Capsule())
                        .foregroundStyle(.black)
                }
                .disabled(step == 3 && favorites.isEmpty)
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
            }
        }
        .foregroundStyle(.white)
        .animation(.easeInOut, value: step)
    }

    private func introPage(_ intro: Intro) -> some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: intro.symbol)
                .font(.system(size: 54, weight: .ultraLight))
                .padding(.bottom, 20)
            Text(intro.italic)
                .font(.system(size: 36, design: .serif))
                .italic()
            Text(intro.bold)
                .font(.system(size: 40, weight: .bold))
                .multilineTextAlignment(.center)
            Text(intro.text)
                .font(.body)
                .foregroundStyle(.white.opacity(0.75))
                .multilineTextAlignment(.center)
                .padding(.top, 8)
            Spacer()
        }
        .padding(.horizontal, 28)
    }

    private func pickerPage(italic: String, bold: String, text: String, selection: Binding<[String]>) -> some View {
        VStack(spacing: 8) {
            Text(italic)
                .font(.system(size: 28, design: .serif))
                .italic()
                .padding(.top, 20)
            Text(bold)
                .font(.system(size: 30, weight: .bold))
            Text(text)
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.7))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            AppPickerList(selected: selection)
                .scrollContentBackground(.hidden)
        }
    }

    private var finalPage: some View {
        VStack(alignment: .leading, spacing: 18) {
            Spacer()
            Text("C'est prêt.")
                .font(.system(size: 40, design: .serif))
                .italic()
            Text("Encore 2 réglages dans iOS (5 min) :")
                .foregroundStyle(.white.opacity(0.8))
            GuideStep(number: 1, text: "**Ajoute le widget** Épure sur ton écran d'accueil (Profil › Ajouter le widget).")
            GuideStep(number: 2, text: "**Crée l'automatisation** Raccourcis pour verrouiller tes distractions (onglet Distractions).")
            Spacer()
        }
        .padding(.horizontal, 28)
    }

    private func next() {
        if step < lastStep {
            step += 1
            return
        }
        var copy = state.data
        copy.favorites = favorites.compactMap { state.app(withID: $0) }
        if copy.groups.isEmpty && !distractions.isEmpty {
            copy.groups = [LockGroup(name: "Réseaux sociaux", appIDs: distractions)]
        }
        copy.onboardingDone = true
        state.data = copy
    }
}
