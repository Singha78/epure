import SwiftUI
import UIKit

struct ProfileView: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 20) {
                        StreakBadge(count: state.streak)
                        CalendarMonthView()
                    }
                    .padding(.vertical, 10)
                }

                Section("Aujourd'hui") {
                    LabeledContent("Déverrouillages", value: "\(state.todayStat.unlocks) / \(state.data.dailyGoal) max")
                    LabeledContent("Ouvertures évitées", value: "\(state.todayStat.avoided)")
                }

                Section("7 derniers jours") {
                    LabeledContent("Déverrouillages", value: "\(state.lastDaysTotal(7).unlocks)")
                    LabeledContent("Ouvertures évitées", value: "\(state.lastDaysTotal(7).avoided)")
                }

                Section {
                    Stepper("Maximum : \(state.data.dailyGoal) / jour", value: $state.data.dailyGoal, in: 0...30)
                } header: {
                    Text("Objectif")
                } footer: {
                    Text("Une journée est validée 🔥 si tu restes sous ce nombre de déverrouillages.")
                }

                Section("Personnalisation") {
                    NavigationLink { ThemeEditorView() } label: {
                        Label("Thème, widget et fond d'écran", systemImage: "paintbrush")
                    }
                    NavigationLink { FavoritesList() } label: {
                        Label("Apps de l'accueil", systemImage: "list.bullet")
                    }
                    NavigationLink { CustomAppsView() } label: {
                        Label("Apps personnalisées", systemImage: "plus.app")
                    }
                }

                Section("Configuration") {
                    NavigationLink { WidgetGuideView() } label: {
                        Label("Ajouter le widget", systemImage: "rectangle.grid.1x2")
                    }
                    NavigationLink { AutomationGuideView() } label: {
                        Label("Bloquer avec Raccourcis", systemImage: "lock.shield")
                    }
                    Button {
                        state.data.onboardingDone = false
                    } label: {
                        Label("Revoir l'introduction", systemImage: "sparkles")
                    }
                }

                Section("Diagnostic") {
                    LabeledContent("Synchro du widget", value: SharedStore.isGroupAvailable ? "✅ OK" : "⚠️ Indisponible")
                    LabeledContent("Version", value: "1.0")
                }
            }
            .navigationTitle("Profil")
        }
    }
}

struct StreakBadge: View {
    let count: Int

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Image(systemName: "flame.fill")
                    .font(.system(size: 96))
                    .foregroundStyle(
                        LinearGradient(colors: [Color.gray.opacity(0.9), Color.gray.opacity(0.3)], startPoint: .top, endPoint: .bottom)
                    )
                Text("\(count)")
                    .font(.system(size: 44, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .offset(y: 16)
            }
            Text(count > 1 ? "jours de suite" : "jour de suite")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct CalendarMonthView: View {
    @EnvironmentObject private var state: AppState
    @State private var monthOffset = 0

    private var calendar: Calendar {
        var c = Calendar.current
        c.firstWeekday = 2
        return c
    }

    private var monthStart: Date {
        let thisMonth = calendar.dateInterval(of: .month, for: Date())?.start ?? Date()
        return calendar.date(byAdding: .month, value: monthOffset, to: thisMonth) ?? thisMonth
    }

    private var cells: [Date?] {
        let first = monthStart
        let weekday = calendar.component(.weekday, from: first)
        let leading = (weekday - calendar.firstWeekday + 7) % 7
        let count = calendar.range(of: .day, in: .month, for: first)?.count ?? 30
        var result: [Date?] = Array(repeating: nil, count: leading)
        for d in 0..<count {
            result.append(calendar.date(byAdding: .day, value: d, to: first))
        }
        return result
    }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
    private let headers = ["LUN", "MAR", "MER", "JEU", "VEN", "SAM", "DIM"]

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text(monthStart, format: .dateTime.month(.wide).year())
                    .font(.headline)
                Spacer()
                Button { monthOffset -= 1 } label: { Image(systemName: "chevron.left") }
                    .buttonStyle(.borderless)
                    .padding(.trailing, 14)
                Button { monthOffset += 1 } label: { Image(systemName: "chevron.right") }
                    .buttonStyle(.borderless)
                    .disabled(monthOffset >= 0)
            }
            .foregroundStyle(.white)

            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(headers, id: \.self) { h in
                    Text(h).font(.caption2).foregroundStyle(.secondary)
                }
                ForEach(Array(cells.enumerated()), id: \.offset) { _, day in
                    if let day {
                        DayCell(day: day, status: state.status(for: day))
                    } else {
                        Color.clear.frame(height: 32)
                    }
                }
            }
        }
        .padding(14)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.25), lineWidth: 1))
    }
}

struct DayCell: View {
    let day: Date
    let status: DayStatus

    private var number: String { "\(Calendar.current.component(.day, from: day))" }

    var body: some View {
        ZStack {
            switch status {
            case .success:
                Circle().stroke(Color.white.opacity(0.85), lineWidth: 1.5)
                Image(systemName: "checkmark").font(.system(size: 11, weight: .bold))
            case .inProgress:
                Circle().stroke(Color.white.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                Text(number).font(.footnote)
            case .failed:
                Text(number).font(.footnote).foregroundStyle(Color.red.opacity(0.85))
            case .future, .untracked:
                Text(number).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .frame(width: 32, height: 32)
    }
}

// MARK: - Thème

struct ThemeEditorView: View {
    @EnvironmentObject private var state: AppState
    @State private var wallpaperSaved = false

    var body: some View {
        List {
            Section {
                WidgetPreview(theme: state.data.theme, apps: Array(state.data.favorites.prefix(5)))
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
            }

            Section("Parcourir les thèmes") {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(ThemePreset.all) { preset in
                            Button {
                                state.data.theme.apply(preset)
                            } label: {
                                PresetSwatch(preset: preset, selected: state.data.theme.presetID == preset.id)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 6)
                }
            }

            Section("Accueil") {
                ColorPicker("Couleur du texte", selection: colorBinding(\.text), supportsOpacity: false)
                ColorPicker("Fond (haut)", selection: colorBinding(\.backgroundTop), supportsOpacity: false)
                ColorPicker("Fond (bas)", selection: colorBinding(\.backgroundBottom), supportsOpacity: false)
                Picker("Police", selection: $state.data.theme.font) {
                    ForEach(FontStyle.allCases) { f in Text(f.label).tag(f) }
                }
                Picker("Taille", selection: $state.data.theme.size) {
                    ForEach(TextSize.allCases) { s in Text(s.label).tag(s) }
                }
                Picker("Alignement", selection: $state.data.theme.alignment) {
                    ForEach(TextAlign.allCases) { a in Text(a.label).tag(a) }
                }
                Toggle("Horloge", isOn: $state.data.theme.showClock)
                if state.data.theme.showClock {
                    Toggle("Horloge à aiguilles", isOn: $state.data.theme.analogClock)
                }
            }

            Section("Widget") {
                ColorPicker("Couleur du widget", selection: colorBinding(\.widgetBackground), supportsOpacity: false)
                ColorPicker("Couleur du texte", selection: colorBinding(\.widgetText), supportsOpacity: false)
            }

            Section {
                Button {
                    saveWallpaper()
                } label: {
                    Label(wallpaperSaved ? "Enregistré dans Photos ✅" : "Enregistrer le fond d'écran", systemImage: "photo")
                }
            } header: {
                Text("Fond d'écran")
            } footer: {
                Text("Ensuite : Réglages › Fond d'écran › Ajouter, et choisis cette image.")
            }
        }
        .navigationTitle("Personnalisation")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func colorBinding(_ keyPath: WritableKeyPath<ThemeSettings, String>) -> Binding<Color> {
        Binding(
            get: { Color(hex: state.data.theme[keyPath: keyPath]) },
            set: { color in
                state.data.theme[keyPath: keyPath] = color.hexString()
                state.data.theme.presetID = "custom"
            }
        )
    }

    private func saveWallpaper() {
        let view = ThemeBackground(theme: state.data.theme).frame(width: 430, height: 932)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 3
        guard let image = renderer.uiImage else { return }
        UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
        wallpaperSaved = true
    }
}

struct WidgetPreview: View {
    let theme: ThemeSettings
    let apps: [AppLink]

    var body: some View {
        VStack(alignment: theme.alignment.horizontal, spacing: 6) {
            ForEach(apps) { app in
                Text(app.name)
                    .font(.system(size: theme.size.widget + 2, design: theme.font.design))
                    .foregroundStyle(Color(hex: theme.widgetText))
            }
        }
        .frame(width: 180, height: 170, alignment: theme.alignment == .center ? .center : .leading)
        .padding(.horizontal, 14)
        .background(Color(hex: theme.widgetBackground), in: RoundedRectangle(cornerRadius: 26))
    }
}

struct PresetSwatch: View {
    let preset: ThemePreset
    let selected: Bool

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                LinearGradient(colors: [Color(hex: preset.top), Color(hex: preset.bottom)], startPoint: .top, endPoint: .bottom)
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(0..<3, id: \.self) { i in
                        Capsule()
                            .fill(Color(hex: preset.text))
                            .frame(width: CGFloat(34 - i * 8), height: 4)
                    }
                }
            }
            .frame(width: 64, height: 96)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(selected ? Color.white : Color.white.opacity(0.2), lineWidth: selected ? 2.5 : 1)
            )
            Text(preset.name).font(.caption2)
        }
    }
}

// MARK: - Apps personnalisées

struct CustomAppsView: View {
    @EnvironmentObject private var state: AppState
    @State private var name = ""
    @State private var kind = 0
    @State private var value = ""

    private var builtURL: String {
        let v = value.trimmingCharacters(in: .whitespaces)
        if kind == 1 {
            let encoded = v.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? v
            return "shortcuts://run-shortcut?name=\(encoded)"
        }
        return v.contains(":") ? v : "\(v)://"
    }

    private var canAdd: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && !value.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        List {
            if !state.data.customApps.isEmpty {
                Section("Mes apps") {
                    ForEach(state.data.customApps) { app in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(app.name)
                            Text(app.url).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .onDelete { offsets in
                        let removed = offsets.map { state.data.customApps[$0].id }
                        state.data.customApps.remove(atOffsets: offsets)
                        state.data.favorites.removeAll { removed.contains($0.id) }
                    }
                }
            }

            Section {
                TextField("Nom affiché (ex. Lydia)", text: $name)
                Picker("Type", selection: $kind) {
                    Text("Lien d'app").tag(0)
                    Text("Raccourci").tag(1)
                }
                .pickerStyle(.segmented)
                TextField(kind == 0 ? "ex. lydia://" : "Nom exact du raccourci", text: $value)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Button("Tester") {
                    state.openURL(AppLink(id: "test", name: name.isEmpty ? "l'app" : name, url: builtURL))
                }
                .disabled(value.isEmpty)
                Button("Ajouter") {
                    let app = AppLink(id: "custom-\(UUID().uuidString)", name: name.trimmingCharacters(in: .whitespaces), url: builtURL, category: "Mes apps")
                    state.data.customApps.append(app)
                    name = ""
                    value = ""
                }
                .disabled(!canAdd)
            } header: {
                Text("Ajouter une app")
            } footer: {
                Text("Astuce universelle : dans Raccourcis, crée un raccourci avec l'action « Ouvrir l'app », nomme-le, puis ajoute-le ici en type Raccourci.")
            }
        }
        .navigationTitle("Apps personnalisées")
        .navigationBarTitleDisplayMode(.inline)
    }
}
