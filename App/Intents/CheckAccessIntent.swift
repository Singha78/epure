import AppIntents
import Foundation

/// App ou groupe à surveiller, choisi dans l'action Raccourcis.
struct DistractionTarget: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Distraction"
    static let defaultQuery = DistractionTargetQuery()

    let id: String
    let name: String
    let isGroup: Bool

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: LocalizedStringResource(stringLiteral: name),
            subtitle: LocalizedStringResource(stringLiteral: isGroup ? "Groupe" : "App")
        )
    }
}

struct DistractionTargetQuery: EntityStringQuery {
    func entities(for identifiers: [String]) async throws -> [DistractionTarget] {
        let all = Self.allTargets()
        return identifiers.compactMap { id in all.first { $0.id == id } }
    }

    func entities(matching string: String) async throws -> [DistractionTarget] {
        Self.allTargets().filter {
            $0.name.range(of: string, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }
    }

    func suggestedEntities() async throws -> [DistractionTarget] {
        Self.allTargets()
    }

    static func allTargets() -> [DistractionTarget] {
        let data = SharedStore.load()
        let groups = data.groups.map {
            DistractionTarget(id: $0.targetKey, name: $0.name, isGroup: true)
        }
        let lockedIDs = Set(data.groups.flatMap { $0.appIDs })
        let apps = Catalog.apps + data.customApps
        let ordered = apps.filter { lockedIDs.contains($0.id) } + apps.filter { !lockedIDs.contains($0.id) }
        return groups + ordered.map {
            DistractionTarget(id: LockTarget.app($0.id), name: $0.name, isGroup: false)
        }
    }
}

/// Action « Vérifier l'accès » : à placer dans une automatisation « Quand l'app est ouverte ».
/// Si la cible est verrouillée, Épure passe au premier plan et affiche l'exercice.
/// Sinon, l'action se termine en silence et l'app s'ouvre normalement.
struct CheckAccessIntent: AppIntent {
    static let title: LocalizedStringResource = "Vérifier l'accès"
    static let description = IntentDescription("Interrompt l'app si elle est verrouillée par Épure. Sinon, ne fait rien.")
    static let supportedModes: IntentModes = [.background, .foreground(.dynamic)]

    @Parameter(title: "App ou groupe")
    var target: DistractionTarget

    static var parameterSummary: some ParameterSummary {
        Summary("Vérifier l'accès à \(\.$target)")
    }

    func perform() async throws -> some IntentResult & ReturnsValue<Bool> {
        let key = target.id
        SharedStore.markChecked(key)

        let data = SharedStore.load()
        guard Gatekeeper.isLocked(target: key, in: data, at: Date()) else {
            return .result(value: false)
        }

        SharedStore.setPending(key)
        do {
            try await continueInForeground(alwaysConfirm: false)
            await MainActor.run {
                AppState.shared.presentUnlock(key)
            }
        } catch {
            // Premier plan refusé : l'exercice s'affichera à la prochaine ouverture d'Épure.
        }
        return .result(value: true)
    }
}
