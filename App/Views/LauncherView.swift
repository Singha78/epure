import SwiftUI

struct LauncherView: View {
    @EnvironmentObject private var state: AppState
    @State private var showSearch = false
    @State private var showEditor = false

    private var theme: ThemeSettings { state.data.theme }
    private var fg: Color { Color(hex: theme.text) }

    var body: some View {
        ZStack {
            ThemeBackground(theme: theme).ignoresSafeArea()

            VStack(alignment: theme.alignment.horizontal, spacing: 0) {
                HStack {
                    Spacer()
                    Button { showEditor = true } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 17))
                            .foregroundStyle(fg.opacity(0.45))
                            .padding(10)
                    }
                    .accessibilityLabel("Modifier les apps")
                }

                if theme.showClock {
                    LauncherClock(theme: theme)
                        .padding(.bottom, 36)
                }

                ScrollView {
                    VStack(alignment: theme.alignment.horizontal, spacing: 14) {
                        if state.data.favorites.isEmpty {
                            Button("Ajoute tes apps essentielles") { showEditor = true }
                                .font(.system(size: 20, design: theme.font.design))
                                .foregroundStyle(fg.opacity(0.7))
                        }
                        ForEach(state.data.favorites) { app in
                            Button { state.launch(app) } label: {
                                HStack(spacing: 10) {
                                    Text(app.name)
                                        .font(.system(size: theme.size.launcher, weight: .regular, design: theme.font.design))
                                        .foregroundStyle(fg)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.6)
                                    if state.isLocked(app) {
                                        Image(systemName: "lock.fill")
                                            .font(.system(size: 12))
                                            .foregroundStyle(fg.opacity(0.35))
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button(role: .destructive) {
                                    state.data.favorites.removeAll { $0.id == app.id }
                                } label: {
                                    Label("Retirer de l'accueil", systemImage: "minus.circle")
                                }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: theme.alignment.frame)
                }
                .scrollBounceBehavior(.basedOnSize)

                HStack {
                    Spacer()
                    Button { showSearch = true } label: {
                        Label("Rechercher", systemImage: "magnifyingglass")
                            .font(.footnote)
                            .foregroundStyle(fg.opacity(0.85))
                            .padding(.horizontal, 18)
                            .padding(.vertical, 10)
                    }
                    .glassEffect()
                    Spacer()
                }
                .padding(.bottom, 12)
            }
            .frame(maxWidth: .infinity, alignment: theme.alignment.frame)
            .padding(.horizontal, 32)
        }
        .sheet(isPresented: $showSearch) {
            SearchView().environmentObject(state)
        }
        .sheet(isPresented: $showEditor) {
            NavigationStack {
                FavoritesList()
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("OK") { showEditor = false }
                        }
                    }
            }
            .environmentObject(state)
        }
    }
}

struct ThemeBackground: View {
    let theme: ThemeSettings

    var body: some View {
        LinearGradient(
            colors: [Color(hex: theme.backgroundTop), Color(hex: theme.backgroundBottom)],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

struct LauncherClock: View {
    let theme: ThemeSettings

    var body: some View {
        TimelineView(.everyMinute) { context in
            VStack(alignment: theme.alignment.horizontal, spacing: 10) {
                if theme.analogClock {
                    AnalogClock(date: context.date, color: Color(hex: theme.text))
                        .frame(width: 140, height: 140)
                } else {
                    Text(context.date, format: .dateTime.hour().minute())
                        .font(.system(size: 64, weight: .thin, design: theme.font.design))
                        .foregroundStyle(Color(hex: theme.text))
                }
                Text(context.date, format: .dateTime.weekday(.wide).day().month(.wide))
                    .font(.system(size: 15, design: theme.font.design))
                    .foregroundStyle(Color(hex: theme.text).opacity(0.6))
            }
        }
    }
}

private func clockPoint(_ center: CGPoint, _ angle: Double, _ length: CGFloat) -> CGPoint {
    CGPoint(x: center.x + length * CGFloat(sin(angle)), y: center.y - length * CGFloat(cos(angle)))
}

struct AnalogClock: View {
    let date: Date
    let color: Color

    var body: some View {
        let comps = Calendar.current.dateComponents([.hour, .minute], from: date)
        let minutes = Double(comps.minute ?? 0)
        let hours = Double((comps.hour ?? 0) % 12) + minutes / 60
        let tint = color

        return Canvas { ctx, size in
            let r = min(size.width, size.height) / 2
            let c = CGPoint(x: size.width / 2, y: size.height / 2)

            for i in 0..<12 {
                let a = Double(i) / 12 * 2 * Double.pi
                let inner = r * (i % 3 == 0 ? 0.74 : 0.82)
                var tick = Path()
                tick.move(to: clockPoint(c, a, inner))
                tick.addLine(to: clockPoint(c, a, r * 0.94))
                ctx.stroke(tick, with: .color(tint.opacity(0.7)), lineWidth: 1.5)
            }

            var hourHand = Path()
            hourHand.move(to: c)
            hourHand.addLine(to: clockPoint(c, hours / 12 * 2 * Double.pi, r * 0.45))
            ctx.stroke(hourHand, with: .color(tint), style: StrokeStyle(lineWidth: 3, lineCap: .round))

            var minuteHand = Path()
            minuteHand.move(to: c)
            minuteHand.addLine(to: clockPoint(c, minutes / 60 * 2 * Double.pi, r * 0.68))
            ctx.stroke(minuteHand, with: .color(tint), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        }
    }
}

struct SearchView: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var results: [AppLink] {
        let sorted = state.allApps.sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return sorted }
        return sorted.filter {
            $0.name.range(of: q, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }
    }

    var body: some View {
        NavigationStack {
            List(results) { app in
                Button {
                    let appState = state
                    dismiss()
                    Task {
                        try? await Task.sleep(for: .milliseconds(400))
                        appState.launch(app)
                    }
                } label: {
                    HStack {
                        Text(app.name).foregroundStyle(.primary)
                        Spacer()
                        if state.isLocked(app) {
                            Image(systemName: "lock.fill").foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Rechercher une app")
            .navigationTitle("Apps")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer") { dismiss() }
                }
            }
        }
    }
}

struct FavoritesList: View {
    @EnvironmentObject private var state: AppState
    @State private var showPicker = false

    var body: some View {
        List {
            Section {
                ForEach(state.data.favorites) { app in
                    Text(app.name)
                }
                .onMove { from, to in state.data.favorites.move(fromOffsets: from, toOffset: to) }
                .onDelete { offsets in state.data.favorites.remove(atOffsets: offsets) }
            } footer: {
                Text("Glisse pour réordonner. 5 à 7 apps, c'est idéal.")
            }

            Section {
                Button { showPicker = true } label: {
                    Label("Ajouter ou retirer des apps", systemImage: "plus")
                }
            }
        }
        .environment(\.editMode, .constant(.active))
        .navigationTitle("Apps de l'accueil")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPicker) {
            NavigationStack {
                AppPickerList(selected: favoriteIDs)
                    .navigationTitle("Accueil")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("OK") { showPicker = false }
                        }
                    }
            }
            .environmentObject(state)
        }
    }

    private var favoriteIDs: Binding<[String]> {
        Binding(
            get: { state.data.favorites.map(\.id) },
            set: { ids in state.data.favorites = ids.compactMap { state.app(withID: $0) } }
        )
    }
}

struct AppPickerList: View {
    @Binding var selected: [String]
    @EnvironmentObject private var state: AppState
    @State private var query = ""

    private struct AppSection: Identifiable {
        let id: String
        let apps: [AppLink]
    }

    private var sections: [AppSection] {
        let q = query.trimmingCharacters(in: .whitespaces)
        let all = state.allApps.filter {
            q.isEmpty || $0.name.range(of: q, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }
        return Catalog.categories.compactMap { category in
            let apps = all.filter { $0.category == category }
            return apps.isEmpty ? nil : AppSection(id: category, apps: apps)
        }
    }

    var body: some View {
        List {
            Section {
                HStack {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField("Rechercher une app", text: $query)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            } footer: {
                Text("\(selected.count) sélectionnée(s)")
            }

            ForEach(sections) { section in
                Section(section.id) {
                    ForEach(section.apps) { app in
                        Button { toggle(app.id) } label: {
                            HStack {
                                Text(app.name).foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: selected.contains(app.id) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(selected.contains(app.id) ? Color.white : Color.secondary)
                                    .font(.system(size: 20))
                            }
                        }
                    }
                }
            }
        }
    }

    private func toggle(_ id: String) {
        if let index = selected.firstIndex(of: id) {
            selected.remove(at: index)
        } else {
            selected.append(id)
        }
    }
}
