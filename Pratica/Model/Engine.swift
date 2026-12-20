import Foundation

enum StepStatus: String, Sendable {
    case done, open, overdue, soon, upcoming
}

struct Reminder: Hashable, Sendable {
    let stepID: String
    let day: Day
    let daysBefore: Int
}

/// Which steps apply to a student, and when each is due. Mirrors tools/engine.py rule for rule.
enum Engine {
    static let soon = 14
    static let remindBefore = [7, 1, 0]

    // MARK: Calendar

    /// Gregorian Easter Sunday (anonymous algorithm).
    static func easter(_ y: Int) -> (month: Int, day: Int) {
        let a = y % 19, b = y / 100, c = y % 100
        let d = b / 4, e = b % 4
        let f = (b + 8) / 25
        let g = (b - f + 1) / 3
        let h = (19 * a + b - d - g + 15) % 30
        let i = c / 4, k = c % 4
        let l = (32 + 2 * e + 2 * i - h - k) % 7
        let m = (a + 11 * h + 22 * l) / 451
        let month = (h + l - 7 * m + 114) / 31
        let day = (h + l - 7 * m + 114) % 31 + 1
        return (month, day)
    }

    static let fixedHolidays: Set<Int> = [101, 106, 425, 501, 602, 815, 1101, 1208, 1225, 1226]

    /// Italian national holidays: the fixed ones, Easter Monday, and 4 October from 2026.
    static func isHoliday(_ day: Day) -> Bool {
        let c = day.components
        if fixedHolidays.contains(c.month * 100 + c.day) { return true }
        if c.month == 10 && c.day == 4 && c.year >= 2026 { return true }
        let e = easter(c.year)
        return day == Day(c.year, e.month, e.day) + 1
    }

    /// Monday to Saturday and not a holiday: the earliest reading of "giorni lavorativi".
    static func isWorkingDay(_ day: Day) -> Bool {
        day.weekday != 6 && !isHoliday(day)
    }

    static func addWorkingDays(_ start: Day, _ n: Int) -> Day {
        var day = start
        var count = 0
        while count < n {
            day = day + 1
            if isWorkingDay(day) { count += 1 }
        }
        return day
    }

    // MARK: Rules

    static func holds(_ condition: String, _ p: Profile, done: [String: Day], today: Day) -> Bool {
        switch condition {
        case "arrived": return p.arrival != nil
        case "notArrived": return p.arrival.map { $0 > today } ?? true
        case "privateHousing": return p.housing == .privateFlat || p.housing == .unsure
        case "hasPermitExpiry": return p.permitExpiry != nil
        case "degreeCourse": return p.course != .other
        default:
            if condition.hasPrefix("done:") {
                return done[String(condition.dropFirst(5))] != nil
            }
            if condition.hasPrefix("health=") {
                return condition.dropFirst(7).split(separator: "|").contains { $0 == p.health.rawValue }
            }
            return false
        }
    }

    static func applies(_ step: Step, _ p: Profile, done: [String: Day], today: Day) -> Bool {
        step.conditions.allSatisfy { holds($0, p, done: done, today: today) }
    }

    static func deadline(_ step: Step, _ p: Profile, done: [String: Day]) -> Day? {
        let r = step.deadline
        let days = r.days ?? 0
        switch r.rule {
        case "arrivalDays": return p.arrival.map { $0 + days }
        case "arrivalWorkingDays": return p.arrival.map { addWorkingDays($0, days) }
        case "permitExpiryMinus": return p.permitExpiry.map { $0 - days }
        case "permitExpiry": return p.permitExpiry
        case "afterDone": return r.step.flatMap { done[$0] }.map { $0 + days }
        default: return nil
        }
    }

    static func status(_ step: Step, _ p: Profile, done: [String: Day], today: Day) -> StepStatus {
        if done[step.id] != nil { return .done }
        guard let d = deadline(step, p, done: done) else { return .open }
        if d < today { return .overdue }
        if d - today <= soon { return .soon }
        return .upcoming
    }

    /// The steps that apply, by phase, then in the order the guide lists them.
    static func plan(_ content: Content, _ p: Profile, done: [String: Day], today: Day) -> [Step] {
        let phaseRank = Dictionary(uniqueKeysWithValues: content.phases.enumerated().map { ($1.id, $0) })
        let order = Dictionary(uniqueKeysWithValues: content.steps.enumerated().map { ($1.id, $0) })
        return content.steps
            .filter { applies($0, p, done: done, today: today) }
            .sorted { a, b in
                let ra = phaseRank[a.phase] ?? .max, rb = phaseRank[b.phase] ?? .max
                return ra != rb ? ra < rb : (order[a.id] ?? 0) < (order[b.id] ?? 0)
            }
    }

    /// Undone steps with a date, soonest first; overdue ones come first of all.
    static func nextUp(_ content: Content, _ p: Profile, done: [String: Day], today: Day) -> [Step] {
        let steps = plan(content, p, done: done, today: today)
        let dated = steps.enumerated().compactMap { k, s -> (Day, Int, Step)? in
            guard done[s.id] == nil, let d = deadline(s, p, done: done) else { return nil }
            return (d, k, s)
        }
        return dated.sorted { $0.0 != $1.0 ? $0.0 < $1.0 : $0.1 < $1.1 }.map { $0.2 }
    }

    /// Every reminder still ahead: 7 days, 1 day and 0 days before each open deadline.
    static func reminders(_ content: Content, _ p: Profile, done: [String: Day], today: Day) -> [Reminder] {
        var out: [Reminder] = []
        for s in plan(content, p, done: done, today: today) {
            guard done[s.id] == nil, let d = deadline(s, p, done: done) else { continue }
            for before in remindBefore where d - before >= today {
                out.append(Reminder(stepID: s.id, day: d - before, daysBefore: before))
            }
        }
        return out.sorted {
            if $0.day != $1.day { return $0.day < $1.day }
            if $0.stepID != $1.stepID { return $0.stepID < $1.stepID }
            return $0.daysBefore > $1.daysBefore
        }
    }
}
