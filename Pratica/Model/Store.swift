import Foundation
import Observation

/// The app's state: the guide, the student's profile and progress. Saved as one JSON file in the app's
/// own Application Support folder; nothing leaves the device.
@MainActor
@Observable
final class AppStore {
    let content: Content
    var profile: Profile { didSet { changed() } }
    var progress: [String: StepProgress] { didSet { changed() } }
    var remindersOn: Bool { didSet { changed() } }

    /// Fixed "today" for screenshots and previews; nil means the real date.
    let todayOverride: Day?
    @ObservationIgnored private let fileURL: URL?
    @ObservationIgnored private var loading = true

    private struct Saved: Codable {
        var profile: Profile
        var progress: [String: StepProgress]
        var remindersOn: Bool
    }

    init(content: Content = .load(), fileURL: URL? = AppStore.defaultFileURL, today: Day? = nil) {
        self.content = content
        self.fileURL = fileURL
        self.todayOverride = today
        var saved = Saved(profile: Profile(), progress: [:], remindersOn: false)
        if let fileURL, let data = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode(Saved.self, from: data) {
            saved = decoded
        }
        profile = saved.profile
        progress = saved.progress
        remindersOn = saved.remindersOn
        loading = false
    }

    nonisolated static var defaultFileURL: URL? {
        guard let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("pratica.json")
    }

    var today: Day { todayOverride ?? Day.today() }

    var done: [String: Day] { progress.compactMapValues { $0.done } }

    // MARK: Queries

    var plan: [Step] { Engine.plan(content, profile, done: done, today: today) }

    var nextUp: [Step] { Engine.nextUp(content, profile, done: done, today: today) }

    func deadline(_ step: Step) -> Day? { Engine.deadline(step, profile, done: done) }

    func status(_ step: Step) -> StepStatus { Engine.status(step, profile, done: done, today: today) }

    func progress(for id: String) -> StepProgress { progress[id] ?? StepProgress() }

    // MARK: Changes

    func markDone(_ id: String, on day: Day? = nil) {
        var p = progress(for: id)
        p.done = day ?? today
        progress[id] = p
    }

    func markUndone(_ id: String) {
        var p = progress(for: id)
        p.done = nil
        progress[id] = p
    }

    func toggleDocument(_ id: String, _ document: String) {
        var p = progress(for: id)
        if p.checked.contains(document) { p.checked.remove(document) } else { p.checked.insert(document) }
        progress[id] = p
    }

    func setNote(_ id: String, _ note: String) {
        var p = progress(for: id)
        p.note = note
        progress[id] = p
    }

    func eraseAll() {
        loading = true
        profile = Profile()
        progress = [:]
        remindersOn = false
        loading = false
        changed()
    }

    private func changed() {
        guard !loading else { return }
        save()
        Task { await Reminders.reschedule(self) }
    }

    private func save() {
        guard let fileURL else { return }
        let saved = Saved(profile: profile, progress: progress, remindersOn: remindersOn)
        if let data = try? JSONEncoder().encode(saved) {
            try? data.write(to: fileURL, options: [.atomic, .completeFileProtection])
        }
    }
}

extension AppStore {
    /// A filled-in student for screenshots: arrived in Turin on 15 September 2027, five days later.
    static func demo() -> AppStore {
        let store = AppStore(fileURL: nil, today: Day(2027, 9, 20))
        store.profile = Profile(arrival: Day(2027, 9, 15), permitExpiry: nil, city: "Turin",
                                university: "Politecnico di Torino", housing: .privateFlat, health: .undecided,
                                course: .master, onboarded: true)
        store.progress = [
            "hospitality": StepProgress(done: Day(2027, 9, 16)),
            "codice-fiscale": StepProgress(done: Day(2027, 9, 17)),
            "permit-request": StepProgress(done: nil, checked: [
                "Kit filled in, with the €16 revenue stamp",
                "Copy of every page of your passport, including the visa",
                "Health insurance policy",
                "Comunicazione di ospitalità and rental contract",
            ], note: "Ask the landlord for a second copy of the contract."),
        ]
        return store
    }
}
