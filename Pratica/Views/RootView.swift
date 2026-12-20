import SwiftUI

struct RootView: View {
    @Environment(AppStore.self) private var store
    var initialTab = 0
    var initialPath: [String] = []
    @State private var tab = 0

    var body: some View {
        if store.profile.onboarded {
            TabView(selection: $tab) {
                PlanView(path: initialPath)
                    .tabItem { Label("Plan", systemImage: "list.bullet.clipboard") }
                    .tag(0)
                ProfileView()
                    .tabItem { Label("You", systemImage: "person.crop.circle") }
                    .tag(1)
                AboutView()
                    .tabItem { Label("About", systemImage: "info.circle") }
                    .tag(2)
            }
            .onAppear { tab = initialTab }
        } else {
            OnboardingView()
        }
    }
}

struct OnboardingView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Every step of Italian paperwork for international students, in order, with the deadline that applies to you.")
                        Text("Answer a few questions. Everything stays on this iPhone.")
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
                ProfileForm()
                Section {
                    Button {
                        store.profile.onboarded = true
                    } label: {
                        Text("Show my plan")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                    }
                } footer: {
                    Text("For non-EU students. General information from official sources, not legal advice. You can change any answer later.")
                }
            }
            .navigationTitle("Pratica")
        }
    }
}

struct AboutView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Pratica puts the paperwork of studying in Italy in order: what to do, when it's due for you, what to bring and what it costs, with a link to the official page behind every step.")
                }
                Section("Not legal advice") {
                    Text("Pratica is an independent guide, not an app of the Italian government, the Polizia di Stato or any university. Rules and fees change, and your Questura, Comune and university may ask for more. Check the official sources before you act.")
                }
                Section("Privacy") {
                    Text("No account, no tracking, no analytics. Your answers and progress are stored only on this iPhone; reminders are scheduled by iOS on the device. The app connects to the internet only when you open a link.")
                }
                Section("This guide") {
                    LabeledContent("Version", value: store.content.version)
                    LabeledContent("Checked", value: store.content.checkedDay?.long ?? store.content.checked)
                    LabeledContent("Steps", value: "\(store.content.steps.count)")
                }
                Section {
                    Link("Privacy policy", destination: URL(string: "https://tunasahin.com/pratica/privacy/")!)
                    Link("Support", destination: URL(string: "https://tunasahin.com/pratica/")!)
                    Link("Source code on GitHub", destination: URL(string: "https://github.com/tunassahin/pratica")!)
                    Link("contact@tunasahin.com", destination: URL(string: "mailto:contact@tunasahin.com")!)
                }
            }
            .navigationTitle("About")
        }
    }
}
