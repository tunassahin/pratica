import SwiftUI

@main
struct PraticaApp: App {
    @State private var store: AppStore
    private let initialTab: Int
    private let initialPath: [String]

    init() {
        // PRATICA_DEMO=1 opens a filled-in student in memory, for screenshots; PRATICA_SCREEN picks the
        // screen ("plan", "you", "about", "onboarding" or "step:<id>"). Normal launches ignore both.
        let env = ProcessInfo.processInfo.environment
        let screen = env["PRATICA_SCREEN"] ?? "plan"
        if env["PRATICA_DEMO"] == "1" {
            let demo = AppStore.demo()
            if screen == "onboarding" {
                demo.profile.onboarded = false
            }
            _store = State(initialValue: demo)
        } else {
            _store = State(initialValue: AppStore())
        }
        initialTab = ["you": 1, "about": 2][screen] ?? 0
        initialPath = screen.hasPrefix("step:") ? [String(screen.dropFirst(5))] : []
    }

    var body: some Scene {
        WindowGroup {
            RootView(initialTab: initialTab, initialPath: initialPath)
                .environment(store)
        }
    }
}
