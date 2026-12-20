import SwiftUI

/// The questions that shape the plan. Used in onboarding and on the "You" tab.
struct ProfileForm: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        @Bindable var store = store
        Section {
            Toggle("I know my arrival date", isOn: optionalDay($store.profile.arrival, default: store.today))
            if let arrival = store.profile.arrival {
                DatePicker("Arrival in Italy", selection: dayBinding($store.profile.arrival, fallback: arrival),
                           displayedComponents: .date)
            }
        } header: {
            Text("Arrival")
        } footer: {
            Text("The permit request is due within 8 working days of this date.")
        }

        Section("Study") {
            TextField("University", text: $store.profile.university)
                .textContentType(.organizationName)
            TextField("City", text: $store.profile.city)
                .textContentType(.addressCity)
            Picker("Course", selection: $store.profile.course) {
                ForEach(Course.allCases) { Text($0.label).tag($0) }
            }
        }

        Section("Living") {
            Picker("Where you'll live", selection: $store.profile.housing) {
                ForEach(Housing.allCases) { Text($0.label).tag($0) }
            }
            Picker("Health cover", selection: $store.profile.health) {
                ForEach(HealthChoice.allCases) { Text($0.label).tag($0) }
            }
        }

        Section {
            Toggle("I have my permit card", isOn: optionalDay($store.profile.permitExpiry, default: store.today + 365))
            if let expiry = store.profile.permitExpiry {
                DatePicker("Expires on", selection: dayBinding($store.profile.permitExpiry, fallback: expiry),
                           displayedComponents: .date)
            }
        } header: {
            Text("Residence permit")
        } footer: {
            Text("With the expiry date, the plan adds renewal and the exams it needs.")
        }
    }

    private func optionalDay(_ value: Binding<Day?>, default fallback: Day) -> Binding<Bool> {
        Binding(get: { value.wrappedValue != nil },
                set: { value.wrappedValue = $0 ? (value.wrappedValue ?? fallback) : nil })
    }

    private func dayBinding(_ value: Binding<Day?>, fallback: Day) -> Binding<Date> {
        Binding(get: { (value.wrappedValue ?? fallback).date() },
                set: { value.wrappedValue = Day(date: $0) })
    }
}

struct ProfileView: View {
    @Environment(AppStore.self) private var store
    @State private var confirmErase = false

    var body: some View {
        @Bindable var store = store
        NavigationStack {
            Form {
                ProfileForm()
                Section {
                    Toggle("Deadline reminders", isOn: Binding(
                        get: { store.remindersOn },
                        set: { on in
                            if on {
                                Task {
                                    store.remindersOn = await Reminders.requestPermission()
                                }
                            } else {
                                store.remindersOn = false
                            }
                        }))
                } header: {
                    Text("Reminders")
                } footer: {
                    Text("A notification at 9:00 one week before, the day before and on the day of each deadline. Scheduled on this iPhone only.")
                }
                Section {
                    Button("Erase everything", role: .destructive) { confirmErase = true }
                } footer: {
                    Text("Removes your answers, progress and notes from this iPhone.")
                }
            }
            .navigationTitle("You")
            .confirmationDialog("Erase everything?", isPresented: $confirmErase, titleVisibility: .visible) {
                Button("Erase", role: .destructive) { store.eraseAll() }
            } message: {
                Text("Your answers, progress and notes will be deleted. This can't be undone.")
            }
        }
    }
}
