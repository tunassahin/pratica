import SwiftUI

struct PlanView: View {
    @Environment(AppStore.self) private var store
    @State var path: [String] = []

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if let next = store.nextUp.first {
                    Section("Next up") {
                        NavigationLink(value: next.id) { NextCard(step: next) }
                    }
                }
                let plan = store.plan
                ForEach(store.content.phases) { phase in
                    let steps = plan.filter { $0.phase == phase.id }
                    if !steps.isEmpty {
                        Section {
                            ForEach(steps) { step in
                                NavigationLink(value: step.id) { StepRow(step: step) }
                            }
                        } header: {
                            Text(phase.title)
                        } footer: {
                            Text(phase.blurb)
                        }
                    }
                }
                Section {
                    Text("Checked against official sources on \(store.content.checkedDay?.long ?? store.content.checked). General information, not legal advice; your Questura and university have the final word.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Your plan")
            .navigationDestination(for: String.self) { id in
                if let step = store.content.step(id) {
                    StepDetailView(step: step)
                }
            }
        }
    }
}

struct NextCard: View {
    @Environment(AppStore.self) private var store
    let step: Step

    var body: some View {
        let status = store.status(step)
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                StatusIcon(status: status)
                Text(store.content.phase(step.phase)?.title ?? "")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
            }
            Text(step.title)
                .font(.title3.weight(.semibold))
            if let d = store.deadline(step) {
                Text("\(d.long) · \(relative(d, from: store.today))")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(status == .overdue ? Color.red : Color.accentColor)
            }
            Text(step.summary)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(3)
        }
        .padding(.vertical, 6)
    }
}
