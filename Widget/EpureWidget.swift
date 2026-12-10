import WidgetKit
import SwiftUI

struct LauncherEntry: TimelineEntry {
    let date: Date
    let apps: [AppLink]
    let theme: ThemeSettings
}

struct LauncherProvider: TimelineProvider {
    func placeholder(in context: Context) -> LauncherEntry {
        LauncherEntry(date: Date(), apps: Catalog.defaultFavorites, theme: ThemeSettings())
    }

    func getSnapshot(in context: Context, completion: @escaping (LauncherEntry) -> Void) {
        completion(Self.currentEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LauncherEntry>) -> Void) {
        let entry = Self.currentEntry()
        completion(Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(3600))))
    }

    static func currentEntry() -> LauncherEntry {
        let data = SharedStore.load()
        return LauncherEntry(date: Date(), apps: data.favorites, theme: data.theme)
    }
}

struct LauncherWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: LauncherEntry

    private var maxApps: Int {
        switch family {
        case .systemLarge: return 8
        default: return 4
        }
    }

    private var fontSize: CGFloat {
        family == .systemSmall ? entry.theme.size.widget - 1 : entry.theme.size.widget
    }

    var body: some View {
        let theme = entry.theme
        let fg = Color(hex: theme.widgetText)

        VStack(alignment: theme.alignment.horizontal, spacing: family == .systemLarge ? 9 : 5) {
            if entry.apps.isEmpty {
                Text("Ouvre Épure pour choisir tes apps")
                    .font(.footnote)
                    .foregroundStyle(fg.opacity(0.7))
            }
            ForEach(entry.apps.prefix(maxApps)) { app in
                if family != .systemSmall, let url = URL(string: app.url) {
                    Link(destination: url) {
                        row(app.name, theme: theme, color: fg)
                    }
                } else {
                    row(app.name, theme: theme, color: fg)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: theme.alignment.frame)
        .widgetURL(family == .systemSmall ? URL(string: "epure://home") : nil)
        .containerBackground(for: .widget) {
            Color(hex: theme.widgetBackground)
        }
    }

    private func row(_ name: String, theme: ThemeSettings, color: Color) -> some View {
        Text(name)
            .font(.system(size: fontSize, weight: .regular, design: theme.font.design))
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }
}

struct LauncherWidget: Widget {
    let kind = "EpureLauncher"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LauncherProvider()) { entry in
            LauncherWidgetView(entry: entry)
        }
        .configurationDisplayName("Épure")
        .description("Tes apps essentielles, en texte.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

@main
struct EpureWidgetBundle: WidgetBundle {
    var body: some Widget {
        LauncherWidget()
    }
}
