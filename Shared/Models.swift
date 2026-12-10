import Foundation
import SwiftUI
import UIKit

// MARK: - Décodage tolérant (les anciennes données restent lisibles après une mise à jour)

extension KeyedDecodingContainer {
    func value<T: Decodable>(_ key: Key, or fallback: T) -> T {
        guard let decoded = try? decodeIfPresent(T.self, forKey: key) else { return fallback }
        return decoded
    }
}

// MARK: - Apps

struct AppLink: Codable, Hashable, Identifiable {
    var id: String
    var name: String
    var url: String
    var category: String = "Mes apps"
}

// MARK: - Thème

enum FontStyle: String, Codable, CaseIterable, Identifiable {
    case system, serif, rounded, mono
    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "Standard"
        case .serif: return "Serif"
        case .rounded: return "Arrondie"
        case .mono: return "Machine"
        }
    }

    var design: Font.Design {
        switch self {
        case .system: return .default
        case .serif: return .serif
        case .rounded: return .rounded
        case .mono: return .monospaced
        }
    }
}

enum TextAlign: String, Codable, CaseIterable, Identifiable {
    case leading, center
    var id: String { rawValue }
    var label: String { self == .leading ? "Gauche" : "Centré" }
    var horizontal: HorizontalAlignment { self == .leading ? .leading : .center }
    var frame: Alignment { self == .leading ? .leading : .center }
    var text: TextAlignment { self == .leading ? .leading : .center }
}

enum TextSize: String, Codable, CaseIterable, Identifiable {
    case small, medium, large
    var id: String { rawValue }

    var label: String {
        switch self {
        case .small: return "Petit"
        case .medium: return "Moyen"
        case .large: return "Grand"
        }
    }

    var launcher: CGFloat {
        switch self {
        case .small: return 26
        case .medium: return 32
        case .large: return 38
        }
    }

    var widget: CGFloat {
        switch self {
        case .small: return 16
        case .medium: return 19
        case .large: return 22
        }
    }
}

struct ThemeSettings: Codable, Equatable {
    var presetID: String = "graphite"
    var backgroundTop: String = "#2C2C2E"
    var backgroundBottom: String = "#1C1C1E"
    var text: String = "#FFFFFF"
    var widgetBackground: String = "#E8E8E8"
    var widgetText: String = "#1C1C1E"
    var font: FontStyle = .system
    var alignment: TextAlign = .leading
    var size: TextSize = .medium
    var showClock: Bool = true
    var analogClock: Bool = true

    enum CodingKeys: String, CodingKey {
        case presetID, backgroundTop, backgroundBottom, text, widgetBackground, widgetText
        case font, alignment, size, showClock, analogClock
    }

    mutating func apply(_ preset: ThemePreset) {
        presetID = preset.id
        backgroundTop = preset.top
        backgroundBottom = preset.bottom
        text = preset.text
        widgetBackground = preset.widgetBackground
        widgetText = preset.widgetText
    }
}

extension ThemeSettings {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = ThemeSettings()
        presetID = c.value(.presetID, or: d.presetID)
        backgroundTop = c.value(.backgroundTop, or: d.backgroundTop)
        backgroundBottom = c.value(.backgroundBottom, or: d.backgroundBottom)
        text = c.value(.text, or: d.text)
        widgetBackground = c.value(.widgetBackground, or: d.widgetBackground)
        widgetText = c.value(.widgetText, or: d.widgetText)
        font = c.value(.font, or: d.font)
        alignment = c.value(.alignment, or: d.alignment)
        size = c.value(.size, or: d.size)
        showClock = c.value(.showClock, or: d.showClock)
        analogClock = c.value(.analogClock, or: d.analogClock)
    }
}

struct ThemePreset: Identifiable {
    let id: String
    let name: String
    let top: String
    let bottom: String
    let text: String
    let widgetBackground: String
    let widgetText: String

    static let all: [ThemePreset] = [
        ThemePreset(id: "graphite", name: "Graphite", top: "#2C2C2E", bottom: "#1C1C1E", text: "#FFFFFF", widgetBackground: "#E8E8E8", widgetText: "#1C1C1E"),
        ThemePreset(id: "nuit", name: "Nuit", top: "#000000", bottom: "#000000", text: "#FFFFFF", widgetBackground: "#000000", widgetText: "#FFFFFF"),
        ThemePreset(id: "crepuscule", name: "Crépuscule", top: "#141420", bottom: "#5B5F9E", text: "#FFFFFF", widgetBackground: "#1B1B2A", widgetText: "#E6E6FA"),
        ThemePreset(id: "papier", name: "Papier", top: "#F4F1EA", bottom: "#E6E0D2", text: "#1E1E1E", widgetBackground: "#FFFFFF", widgetText: "#1E1E1E"),
        ThemePreset(id: "brume", name: "Brume", top: "#E6E8EC", bottom: "#C3C9D6", text: "#1F2430", widgetBackground: "#F5F6F8", widgetText: "#1F2430"),
        ThemePreset(id: "foret", name: "Forêt", top: "#0F1A14", bottom: "#24392C", text: "#EAF2EC", widgetBackground: "#16241B", widgetText: "#EAF2EC"),
        ThemePreset(id: "sable", name: "Sable", top: "#EADFCB", bottom: "#CDB896", text: "#2B2418", widgetBackground: "#F3EBDD", widgetText: "#2B2418")
    ]
}

extension Color {
    init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "#", with: "")
        if s.count == 3 { s = s.map { "\($0)\($0)" }.joined() }
        var value: UInt64 = 0
        Scanner(string: s).scanHexInt64(&value)
        let r = Double((value >> 16) & 0xFF) / 255
        let g = Double((value >> 8) & 0xFF) / 255
        let b = Double(value & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1)
    }

    func hexString() -> String {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a)
        func byte(_ v: CGFloat) -> Int { Int((min(max(v, 0), 1) * 255).rounded()) }
        return String(format: "#%02X%02X%02X", byte(r), byte(g), byte(b))
    }
}

// MARK: - Verrous

enum ScheduleMode: String, Codable, CaseIterable, Identifiable {
    case always, window
    var id: String { rawValue }
    var label: String { self == .always ? "Toujours" : "Horaire" }
}

enum ExerciseKind: String, Codable, CaseIterable, Identifiable {
    case choice, breathing, pushups
    var id: String { rawValue }

    var label: String {
        switch self {
        case .choice: return "Au choix"
        case .breathing: return "Respiration"
        case .pushups: return "Pompes"
        }
    }
}

struct LockGroup: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var name: String = "Distractions"
    var appIDs: [String] = []
    var enabled: Bool = true
    var schedule: ScheduleMode = .always
    var startMinute: Int = 9 * 60
    var endMinute: Int = 18 * 60
    /// Jours actifs (Calendar.weekday : 1 = dimanche … 7 = samedi)
    var weekdays: [Int] = [1, 2, 3, 4, 5, 6, 7]
    var exercise: ExerciseKind = .choice
    var breathCycles: Int = 3
    var pushups: Int = 10
    var unlockMinutes: Int = 10

    enum CodingKeys: String, CodingKey {
        case id, name, appIDs, enabled, schedule, startMinute, endMinute, weekdays
        case exercise, breathCycles, pushups, unlockMinutes
    }

    var targetKey: String { LockTarget.group(id) }
}

extension LockGroup {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = LockGroup()
        id = c.value(.id, or: d.id)
        name = c.value(.name, or: d.name)
        appIDs = c.value(.appIDs, or: d.appIDs)
        enabled = c.value(.enabled, or: d.enabled)
        schedule = c.value(.schedule, or: d.schedule)
        startMinute = c.value(.startMinute, or: d.startMinute)
        endMinute = c.value(.endMinute, or: d.endMinute)
        weekdays = c.value(.weekdays, or: d.weekdays)
        exercise = c.value(.exercise, or: d.exercise)
        breathCycles = c.value(.breathCycles, or: d.breathCycles)
        pushups = c.value(.pushups, or: d.pushups)
        unlockMinutes = c.value(.unlockMinutes, or: d.unlockMinutes)
    }
}

struct DayStat: Codable, Hashable {
    var unlocks: Int = 0
    var avoided: Int = 0

    enum CodingKeys: String, CodingKey { case unlocks, avoided }
}

extension DayStat {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        unlocks = c.value(.unlocks, or: 0)
        avoided = c.value(.avoided, or: 0)
    }
}

// MARK: - Données de l'app

struct AppData: Codable {
    var favorites: [AppLink]
    var customApps: [AppLink]
    var groups: [LockGroup]
    /// Clé = cible ("app:instagram" ou "group:UUID"), valeur = fin du déverrouillage
    var unlockedUntil: [String: Date]
    /// Clé = jour "yyyy-MM-dd"
    var stats: [String: DayStat]
    var dailyGoal: Int
    var installDate: Date
    var onboardingDone: Bool
    var theme: ThemeSettings

    enum CodingKeys: String, CodingKey {
        case favorites, customApps, groups, unlockedUntil, stats, dailyGoal, installDate, onboardingDone, theme
    }

    static func initial() -> AppData {
        AppData(
            favorites: Catalog.defaultFavorites,
            customApps: [],
            groups: [],
            unlockedUntil: [:],
            stats: [:],
            dailyGoal: 3,
            installDate: Date(),
            onboardingDone: false,
            theme: ThemeSettings()
        )
    }
}

extension AppData {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = AppData.initial()
        favorites = c.value(.favorites, or: d.favorites)
        customApps = c.value(.customApps, or: d.customApps)
        groups = c.value(.groups, or: d.groups)
        unlockedUntil = c.value(.unlockedUntil, or: d.unlockedUntil)
        stats = c.value(.stats, or: d.stats)
        dailyGoal = c.value(.dailyGoal, or: d.dailyGoal)
        installDate = c.value(.installDate, or: d.installDate)
        onboardingDone = c.value(.onboardingDone, or: d.onboardingDone)
        theme = c.value(.theme, or: d.theme)
    }
}
