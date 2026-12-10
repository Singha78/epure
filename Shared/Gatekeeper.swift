import Foundation

/// Identifiants de cible : "app:instagram" ou "group:<UUID>".
enum LockTarget {
    static func app(_ id: String) -> String { "app:\(id)" }
    static func group(_ id: UUID) -> String { "group:\(id.uuidString)" }

    static func appID(_ target: String) -> String? {
        target.hasPrefix("app:") ? String(target.dropFirst(4)) : nil
    }

    static func groupID(_ target: String) -> String? {
        target.hasPrefix("group:") ? String(target.dropFirst(6)) : nil
    }
}

enum DayKey {
    static func string(for date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static var today: String { string(for: Date()) }
}

/// Décide si une app ou un groupe est verrouillé à un instant donné.
enum Gatekeeper {
    static func isScheduleActive(_ group: LockGroup, at date: Date, calendar: Calendar = .current) -> Bool {
        guard group.enabled else { return false }
        switch group.schedule {
        case .always:
            return true
        case .window:
            let c = calendar.dateComponents([.hour, .minute, .weekday], from: date)
            let minute = (c.hour ?? 0) * 60 + (c.minute ?? 0)
            let today = c.weekday ?? 1
            let yesterday = today == 1 ? 7 : today - 1
            let start = group.startMinute
            let end = group.endMinute
            if start == end { return group.weekdays.contains(today) }
            if start < end {
                return group.weekdays.contains(today) && minute >= start && minute < end
            }
            // Plage de nuit (ex. 22:00 → 07:00)
            return (group.weekdays.contains(today) && minute >= start)
                || (group.weekdays.contains(yesterday) && minute < end)
        }
    }

    static func isLocked(target: String, in data: AppData, at date: Date = Date()) -> Bool {
        if let until = data.unlockedUntil[target], until > date { return false }

        if let gid = LockTarget.groupID(target) {
            guard let group = data.groups.first(where: { $0.id.uuidString == gid }) else { return false }
            return isScheduleActive(group, at: date)
        }

        guard let appID = LockTarget.appID(target) else { return false }
        let active = data.groups.filter { $0.appIDs.contains(appID) && isScheduleActive($0, at: date) }
        guard !active.isEmpty else { return false }
        for group in active {
            if let until = data.unlockedUntil[group.targetKey], until > date { return false }
        }
        return true
    }
}
