import Foundation

/// Stockage partagé entre l'app, le widget et l'action Raccourcis.
enum SharedStore {
    static let fallbackGroupID = "group.app.epure.minimal"

    /// Sideloadly peut renommer l'App Group au moment de la signature :
    /// on lit donc l'identifiant réel dans le profil embarqué.
    static let groupID: String = provisionedAppGroup() ?? fallbackGroupID

    static var isGroupAvailable: Bool {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID) != nil
    }

    static let defaults: UserDefaults = {
        if FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID) != nil,
           let shared = UserDefaults(suiteName: groupID) {
            return shared
        }
        return UserDefaults.standard
    }()

    private static let dataKey = "epure.data.v1"
    private static let checksKey = "epure.checks.v1"
    private static let pendingTargetKey = "epure.pending.target"
    private static let pendingTimeKey = "epure.pending.time"

    // MARK: Données principales

    static func load() -> AppData {
        guard let raw = defaults.data(forKey: dataKey),
              let decoded = try? JSONDecoder().decode(AppData.self, from: raw) else {
            return AppData.initial()
        }
        return decoded
    }

    static func save(_ data: AppData) {
        guard let raw = try? JSONEncoder().encode(data) else { return }
        defaults.set(raw, forKey: dataKey)
    }

    // MARK: Canal de l'action Raccourcis (clés séparées pour ne rien écraser)

    static func markChecked(_ target: String) {
        var dict = (defaults.dictionary(forKey: checksKey) as? [String: Double]) ?? [:]
        dict[target] = Date().timeIntervalSince1970
        defaults.set(dict, forKey: checksKey)
    }

    static func lastChecks() -> [String: Date] {
        let dict = (defaults.dictionary(forKey: checksKey) as? [String: Double]) ?? [:]
        return dict.mapValues { Date(timeIntervalSince1970: $0) }
    }

    static func setPending(_ target: String) {
        defaults.set(target, forKey: pendingTargetKey)
        defaults.set(Date().timeIntervalSince1970, forKey: pendingTimeKey)
    }

    static func takePending(maxAge: TimeInterval = 90) -> String? {
        guard let target = defaults.string(forKey: pendingTargetKey) else { return nil }
        let time = defaults.double(forKey: pendingTimeKey)
        defaults.removeObject(forKey: pendingTargetKey)
        guard Date().timeIntervalSince1970 - time < maxAge else { return nil }
        return target
    }

    // MARK: App Group depuis embedded.mobileprovision

    private static func provisionedAppGroup() -> String? {
        guard let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
              let raw = try? Data(contentsOf: url),
              let start = raw.range(of: Data("<?xml".utf8)),
              let end = raw.range(of: Data("</plist>".utf8), in: start.lowerBound..<raw.endIndex) else {
            return nil
        }
        let plistData = raw.subdata(in: start.lowerBound..<end.upperBound)
        guard let plist = try? PropertyListSerialization.propertyList(from: plistData, options: [], format: nil) as? [String: Any],
              let entitlements = plist["Entitlements"] as? [String: Any],
              let groups = entitlements["com.apple.security.application-groups"] as? [String] else {
            return nil
        }
        return groups.first { !$0.contains("*") }
    }
}
