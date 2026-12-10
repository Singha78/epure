import SwiftUI
import UIKit
import WidgetKit

struct UnlockRequest: Identifiable, Equatable {
    let id = UUID()
    let target: String
}

enum DayStatus {
    case future, untracked, success, failed, inProgress
}

@MainActor
final class AppState: ObservableObject {
    static let shared = AppState()

    @Published var data: AppData {
        didSet {
            SharedStore.save(data)
            if oldValue.favorites != data.favorites || oldValue.theme != data.theme {
                WidgetCenter.shared.reloadAllTimelines()
            }
        }
    }

    @Published var unlockRequest: UnlockRequest?
    @Published var errorMessage: String?
    @Published var lastChecks: [String: Date] = [:]

    private init() {
        data = SharedStore.load()
        SharedStore.save(data)
        lastChecks = SharedStore.lastChecks()
    }

    // MARK: - Apps

    var allApps: [AppLink] { Catalog.apps + data.customApps }

    func app(withID id: String) -> AppLink? {
        allApps.first { $0.id == id }
    }

    func isLocked(_ app: AppLink) -> Bool {
        Gatekeeper.isLocked(target: LockTarget.app(app.id), in: data)
    }

    /// Depuis le launcher : exercice si l'app est verrouillée, sinon ouverture directe.
    func launch(_ app: AppLink) {
        let target = LockTarget.app(app.id)
        if Gatekeeper.isLocked(target: target, in: data) {
            presentUnlock(target)
        } else {
            openURL(app)
        }
    }

    func openURL(_ app: AppLink) {
        guard let url = URL(string: app.url) else {
            errorMessage = "Le lien de \(app.name) est invalide."
            return
        }
        Task {
            let ok = await UIApplication.shared.open(url, options: [:])
            if !ok {
                errorMessage = "Impossible d'ouvrir \(app.name). Vérifie qu'elle est installée."
            }
        }
    }

    // MARK: - Déverrouillage

    func presentUnlock(_ target: String) {
        if unlockRequest?.target == target { return }
        unlockRequest = UnlockRequest(target: target)
    }

    func completeUnlock(target: String, minutes: Int) {
        let now = Date()
        var copy = data
        copy.unlockedUntil = copy.unlockedUntil.filter { $0.value > now }
        copy.unlockedUntil[target] = now.addingTimeInterval(TimeInterval(minutes * 60))
        copy.stats[DayKey.today, default: DayStat()].unlocks += 1
        data = copy
    }

    func recordAvoided() {
        data.stats[DayKey.today, default: DayStat()].avoided += 1
    }

    func lockGroup(forTarget target: String) -> LockGroup? {
        if let gid = LockTarget.groupID(target) {
            return data.groups.first { $0.id.uuidString == gid }
        }
        guard let appID = LockTarget.appID(target) else { return nil }
        let now = Date()
        return data.groups.first { $0.appIDs.contains(appID) && Gatekeeper.isScheduleActive($0, at: now) }
            ?? data.groups.first { $0.appIDs.contains(appID) }
    }

    func title(forTarget target: String) -> String {
        if LockTarget.groupID(target) != nil, let group = lockGroup(forTarget: target) {
            return group.name
        }
        if let appID = LockTarget.appID(target), let found = app(withID: appID) {
            return found.name
        }
        return "cette app"
    }

    func apps(forTarget target: String) -> [AppLink] {
        if LockTarget.groupID(target) != nil {
            return (lockGroup(forTarget: target)?.appIDs ?? []).compactMap { app(withID: $0) }
        }
        if let appID = LockTarget.appID(target), let found = app(withID: appID) {
            return [found]
        }
        return []
    }

    func unlockRemaining(for group: LockGroup) -> TimeInterval? {
        let now = Date()
        let keys = [group.targetKey] + group.appIDs.map { LockTarget.app($0) }
        guard let until = keys.compactMap({ data.unlockedUntil[$0] }).filter({ $0 > now }).max() else {
            return nil
        }
        return until.timeIntervalSince(now)
    }

    func automationDetected(for group: LockGroup) -> Bool {
        let keys = [group.targetKey] + group.appIDs.map { LockTarget.app($0) }
        return keys.contains { lastChecks[$0] != nil }
    }

    func upsert(_ group: LockGroup) {
        if let index = data.groups.firstIndex(where: { $0.id == group.id }) {
            data.groups[index] = group
        } else {
            data.groups.append(group)
        }
    }

    func delete(_ group: LockGroup) {
        data.groups.removeAll { $0.id == group.id }
    }

    // MARK: - Liens entrants et retour au premier plan

    func handle(url: URL) {
        guard url.scheme == "epure" else { return }
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let target = items.first { $0.name == "target" }?.value
        let appID = items.first { $0.name == "id" }?.value
        switch url.host {
        case "unlock":
            if let target { presentUnlock(target) }
        case "open":
            if let appID, let found = app(withID: appID) { launch(found) }
        default:
            break
        }
    }

    func becameActive() {
        lastChecks = SharedStore.lastChecks()
        if let target = SharedStore.takePending() {
            presentUnlock(target)
        }
        objectWillChange.send()
    }

    // MARK: - Série et statistiques

    var todayStat: DayStat { data.stats[DayKey.today] ?? DayStat() }

    func status(for day: Date) -> DayStatus {
        let cal = Calendar.current
        let start = cal.startOfDay(for: day)
        let today = cal.startOfDay(for: Date())
        let install = cal.startOfDay(for: data.installDate)
        if start > today { return .future }
        if start < install { return .untracked }
        let stat = data.stats[DayKey.string(for: day)] ?? DayStat()
        let ok = stat.unlocks <= data.dailyGoal
        if start == today { return ok ? .inProgress : .failed }
        return ok ? .success : .failed
    }

    var streak: Int {
        let cal = Calendar.current
        var count = 0
        var day = Date()
        while true {
            let s = status(for: day)
            guard s == .success || s == .inProgress else { break }
            count += 1
            guard let previous = cal.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }

    func lastDaysTotal(_ days: Int) -> DayStat {
        let cal = Calendar.current
        var total = DayStat()
        for offset in 0..<days {
            guard let day = cal.date(byAdding: .day, value: -offset, to: Date()) else { continue }
            let s = data.stats[DayKey.string(for: day)] ?? DayStat()
            total.unlocks += s.unlocks
            total.avoided += s.avoided
        }
        return total
    }
}
