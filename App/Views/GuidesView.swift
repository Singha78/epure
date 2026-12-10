import SwiftUI
import UIKit

struct GuideStep: View {
    let number: Int
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Text("\(number)")
                .font(.subheadline.weight(.bold))
                .frame(width: 28, height: 28)
                .background(Color.white, in: Circle())
                .foregroundStyle(.black)
            Text(LocalizedStringKey(text))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 4)
    }
}

struct AutomationGuideView: View {
    @EnvironmentObject private var state: AppState

    private let steps = [
        "Ouvre **Raccourcis** › onglet **Automatisation** › **+** (Nouvelle automatisation).",
        "Choisis **App**, sélectionne les apps du groupe (ex. Instagram, TikTok), coche **Est ouverte**, puis **Exécuter immédiatement** › **Suivant**.",
        "Touche **Nouveau raccourci vide** › **Ajouter une action**, puis cherche **Épure**.",
        "Choisis **Vérifier l'accès**, touche le mot bleu et sélectionne ton **groupe**.",
        "Touche **OK** ✅. Ouvre une des apps : l'exercice doit apparaître."
    ]

    var body: some View {
        List {
            Section {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    GuideStep(number: index + 1, text: step)
                }
                Button {
                    if let url = URL(string: "shortcuts://") { UIApplication.shared.open(url) }
                } label: {
                    Label("Ouvrir Raccourcis", systemImage: "arrow.up.forward.app")
                }
            } header: {
                Text("Une automatisation par groupe · 2 min")
            } footer: {
                Text("Si iOS demande la permission d'ouvrir Épure, touche « Toujours autoriser ».")
            }

            Section("Détection") {
                if state.data.groups.isEmpty {
                    Text("Crée d'abord un groupe dans l'onglet Distractions.")
                        .foregroundStyle(.secondary)
                }
                ForEach(state.data.groups) { group in
                    HStack {
                        Text(group.name)
                        Spacer()
                        if state.automationDetected(for: group) {
                            Label("Détectée", systemImage: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                        } else {
                            Text("Pas encore")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            Section("Pourquoi Raccourcis ?") {
                Text("iOS réserve le blocage « Temps d'écran » aux apps validées par Apple. Une app installée avec Sideloadly passe donc par les automatisations Raccourcis : même résultat, l'app est interrompue dès son ouverture.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Bloquer les apps")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { state.becameActive() }
    }
}

struct WidgetGuideView: View {
    private let steps = [
        "Appui long sur un espace vide de l'écran d'accueil › **Modifier** › **Ajouter un widget**.",
        "Cherche **Épure** et choisis la **grande** taille.",
        "Place le widget, puis touche **OK**.",
        "Appui long › touche les points des pages en bas › **décoche les autres pages**. Tes apps restent dans la Bibliothèque d'apps.",
        "Applique le fond d'écran Épure : Profil › Thème › **Enregistrer le fond d'écran**."
    ]

    var body: some View {
        List {
            Section {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    GuideStep(number: index + 1, text: step)
                }
            } header: {
                Text("Ton dumb phone en 3 min")
            } footer: {
                Text("Le widget affiche tes apps de l'accueil, avec les couleurs choisies dans Personnalisation.")
            }

            if !SharedStore.isGroupAvailable {
                Section {
                    Text("⚠️ La synchronisation avec le widget est indisponible avec cette signature. Le widget affichera la liste par défaut.")
                        .font(.footnote)
                }
            }
        }
        .navigationTitle("Widget")
        .navigationBarTitleDisplayMode(.inline)
    }
}
