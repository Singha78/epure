import SwiftUI

struct DistractionsView: View {
    @EnvironmentObject private var state: AppState
    @State private var editing: LockGroup?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if !state.data.groups.isEmpty && !state.data.groups.allSatisfy({ state.automationDetected(for: $0) }) {
                        NavigationLink {
                            AutomationGuideView()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "exclamationmark.triangle")
                                    .font(.title3)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Dernière étape : l'automatisation")
                                        .font(.headline)
                                    Text("Sans elle, le verrou ne marche que depuis Épure. 2 min par groupe.")
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                        .multilineTextAlignment(.leading)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(.secondary)
                            }
                            .padding(16)
                            .background(Color.orange.opacity(0.18), in: RoundedRectangle(cornerRadius: 18))
                        }
                        .buttonStyle(.plain)
                    }

                    if state.data.groups.isEmpty {
                        Text("Aucun verrou pour l'instant.\nAjoute un groupe d'apps qui te distraient.")
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 30)
                    }

                    ForEach(state.data.groups) { group in
                        Button { editing = group } label: {
                            GroupCard(group: group)
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        editing = LockGroup(name: state.data.groups.isEmpty ? "Réseaux sociaux" : "Nouveau groupe")
                    } label: {
                        Image(systemName: "plus")
                            .font(.title3)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.3), lineWidth: 1.5))
                            .contentShape(RoundedRectangle(cornerRadius: 18))
                    }
                    .buttonStyle(.plain)
                }
                .padding(20)
            }
            .navigationTitle("Distractions")
            .onAppear { state.becameActive() }
            .sheet(item: $editing) { group in
                GroupEditorView(group: group)
                    .environmentObject(state)
            }
        }
    }
}

struct GroupCard: View {
    let group: LockGroup
    @EnvironmentObject private var state: AppState

    private var appNames: String {
        let names = group.appIDs.compactMap { state.app(withID: $0)?.name }
        return names.isEmpty ? "Aucune app" : names.joined(separator: " · ")
    }

    private var scheduleText: String {
        switch group.schedule {
        case .always:
            return "Toujours"
        case .window:
            return "\(Self.time(group.startMinute)) → \(Self.time(group.endMinute)) · \(Self.days(group.weekdays))"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(group.name).font(.headline)
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.secondary)
            }
            Text(scheduleText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(appNames)
                .font(.subheadline)
                .lineLimit(2)
            HStack(spacing: 8) {
                statusPill
                if state.automationDetected(for: group) {
                    Label("Automatisation OK", systemImage: "checkmark")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.85), lineWidth: 1.5))
        .contentShape(RoundedRectangle(cornerRadius: 18))
    }

    @ViewBuilder
    private var statusPill: some View {
        if !group.enabled {
            pill("Désactivé", color: .gray)
        } else if let remaining = state.unlockRemaining(for: group) {
            pill("Déverrouillé · \(Int(ceil(remaining / 60))) min", color: .orange)
        } else if Gatekeeper.isScheduleActive(group, at: Date()) {
            pill("Verrou actif", color: .green)
        } else {
            pill("Hors horaire", color: .gray)
        }
    }

    private func pill(_ text: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(text).font(.caption.weight(.semibold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(color.opacity(0.15), in: Capsule())
    }

    static func time(_ minute: Int) -> String {
        String(format: "%02d:%02d", minute / 60, minute % 60)
    }

    static func days(_ weekdays: [Int]) -> String {
        let set = Set(weekdays)
        if set.count == 7 { return "tous les jours" }
        if set == [2, 3, 4, 5, 6] { return "lun → ven" }
        if set == [1, 7] { return "week-end" }
        let names = [2: "lun", 3: "mar", 4: "mer", 5: "jeu", 6: "ven", 7: "sam", 1: "dim"]
        return [2, 3, 4, 5, 6, 7, 1].filter { set.contains($0) }.compactMap { names[$0] }.joined(separator: ", ")
    }
}

struct GroupEditorView: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var draft: LockGroup
    @State private var confirmDelete = false

    init(group: LockGroup) {
        _draft = State(initialValue: group)
    }

    private var isNew: Bool { !state.data.groups.contains { $0.id == draft.id } }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Nom du groupe", text: $draft.name)
                    Toggle("Verrou activé", isOn: $draft.enabled)
                }

                Section("Apps") {
                    NavigationLink {
                        AppPickerList(selected: $draft.appIDs)
                            .navigationTitle("Apps à verrouiller")
                            .navigationBarTitleDisplayMode(.inline)
                    } label: {
                        LabeledContent("Apps", value: draft.appIDs.isEmpty ? "Choisir" : "\(draft.appIDs.count)")
                    }
                }

                Section("Quand") {
                    Picker("Mode", selection: $draft.schedule) {
                        ForEach(ScheduleMode.allCases) { mode in
                            Text(mode.label).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    if draft.schedule == .window {
                        DatePicker("Début", selection: minuteBinding(\.startMinute), displayedComponents: .hourAndMinute)
                        DatePicker("Fin", selection: minuteBinding(\.endMinute), displayedComponents: .hourAndMinute)
                        WeekdayPicker(selection: $draft.weekdays)
                    }
                }

                Section {
                    Picker("Exercice", selection: $draft.exercise) {
                        ForEach(ExerciseKind.allCases) { kind in
                            Text(kind.label).tag(kind)
                        }
                    }
                    if draft.exercise != .pushups {
                        Stepper("Respirations : \(draft.breathCycles)", value: $draft.breathCycles, in: 1...10)
                    }
                    if draft.exercise != .breathing {
                        Stepper("Pompes : \(draft.pushups)", value: $draft.pushups, in: 3...50)
                    }
                    Picker("Accès accordé", selection: $draft.unlockMinutes) {
                        ForEach([5, 10, 15, 30, 60], id: \.self) { m in
                            Text("\(m) min").tag(m)
                        }
                    }
                } header: {
                    Text("Pour déverrouiller")
                } footer: {
                    Text("Respiration : environ 12 s par cycle. Pompes : téléphone posé au sol, le capteur de proximité compte.")
                }

                if !isNew {
                    Section {
                        Button("Supprimer ce groupe", role: .destructive) { confirmDelete = true }
                    }
                }
            }
            .navigationTitle(isNew ? "Nouveau groupe" : draft.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") {
                        state.upsert(draft)
                        dismiss()
                    }
                    .disabled(draft.appIDs.isEmpty || draft.name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .confirmationDialog("Supprimer « \(draft.name) » ?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Supprimer", role: .destructive) {
                    state.delete(draft)
                    dismiss()
                }
            }
        }
    }

    private func minuteBinding(_ keyPath: WritableKeyPath<LockGroup, Int>) -> Binding<Date> {
        Binding(
            get: {
                let m = draft[keyPath: keyPath]
                return Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: Date()) ?? Date()
            },
            set: { date in
                let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                draft[keyPath: keyPath] = (c.hour ?? 0) * 60 + (c.minute ?? 0)
            }
        )
    }
}

struct WeekdayPicker: View {
    @Binding var selection: [Int]
    private let order = [2, 3, 4, 5, 6, 7, 1]
    private let letters = ["L", "M", "M", "J", "V", "S", "D"]

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<7, id: \.self) { i in
                let day = order[i]
                let on = selection.contains(day)
                Button {
                    if on { selection.removeAll { $0 == day } } else { selection.append(day) }
                } label: {
                    Text(letters[i])
                        .font(.subheadline.weight(.semibold))
                        .frame(width: 36, height: 36)
                        .background(on ? Color.white : Color.white.opacity(0.1), in: Circle())
                        .foregroundStyle(on ? Color.black : Color.white)
                }
                .buttonStyle(.borderless)
            }
        }
        .frame(maxWidth: .infinity)
    }
}
