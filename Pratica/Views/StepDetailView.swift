import SwiftUI

struct StepDetailView: View {
    @Environment(AppStore.self) private var store
    let step: Step
    @State private var note = ""

    var body: some View {
        let progress = store.progress(for: step.id)
        let status = store.status(step)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                deadlinePanel(status)
                if !step.how.isEmpty {
                    Panel(title: "How it works") {
                        ForEach(Array(step.how.enumerated()), id: \.offset) { k, line in
                            HStack(alignment: .top, spacing: 10) {
                                Text("\(k + 1)")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(Color.accentColor)
                                    .frame(width: 18, alignment: .leading)
                                Text(line)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }
                if !step.documents.isEmpty {
                    Panel(title: "Bring · \(progress.checked.intersection(step.documents).count) of \(step.documents.count) ready") {
                        ForEach(step.documents, id: \.self) { doc in
                            Button {
                                store.toggleDocument(step.id, doc)
                            } label: {
                                HStack(alignment: .top, spacing: 10) {
                                    Image(systemName: progress.checked.contains(doc) ? "checkmark.square.fill" : "square")
                                        .foregroundStyle(progress.checked.contains(doc) ? Color.accentColor : .secondary)
                                    Text(doc)
                                        .foregroundStyle(.primary)
                                        .multilineTextAlignment(.leading)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(progress.checked.contains(doc) ? .isSelected : [])
                        }
                    }
                }
                if !step.costs.isEmpty {
                    costsPanel
                }
                if !step.place.isEmpty {
                    Panel(title: "Where") { Text(step.place) }
                }
                Panel(title: "Official sources") {
                    ForEach(step.sources, id: \.url) { source in
                        if let url = URL(string: source.url) {
                            Link(destination: url) {
                                HStack(alignment: .top) {
                                    Text(source.title).multilineTextAlignment(.leading)
                                    Spacer()
                                    Image(systemName: "arrow.up.right.square")
                                }
                            }
                        }
                    }
                    Text("Checked on \(store.content.checkedDay?.long ?? store.content.checked).")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    if let mail = reportURL {
                        Link("Something changed? Tell us", destination: mail)
                            .font(.footnote)
                    }
                }
                Panel(title: "Your notes") {
                    TextField("Office hours, appointment codes…", text: $note, axis: .vertical)
                        .lineLimit(2...6)
                        .onChange(of: note) { _, value in store.setNote(step.id, value) }
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(step.title)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) { doneBar(progress) }
        .onAppear { note = progress.note }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(store.content.phase(step.phase)?.title ?? "")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
            Text(step.title)
                .font(.title2.weight(.bold))
            Text(step.summary)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private func deadlinePanel(_ status: StepStatus) -> some View {
        if let d = store.deadline(step) {
            Panel(title: "Deadline") {
                Text(d.long)
                    .font(.title3.weight(.semibold))
                Text(status == .done ? "Done" : relative(d, from: store.today).capitalizedFirst)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(status.color == .secondary ? Color.accentColor : status.color)
                if !step.deadline.note.isEmpty {
                    Text(step.deadline.note)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        } else if !step.deadline.note.isEmpty {
            Panel(title: "When") {
                Text(step.deadline.note)
            }
        }
    }

    private var costsPanel: some View {
        let required = step.costs.filter { !$0.isOptional }
        let total = required.reduce(0) { $0 + $1.amount }
        return Panel(title: "Costs") {
            ForEach(step.costs, id: \.label) { cost in
                HStack(alignment: .firstTextBaseline) {
                    Text(cost.label)
                        .foregroundStyle(cost.isOptional ? .secondary : .primary)
                    Spacer()
                    Text(euros(cost.amount))
                        .monospacedDigit()
                        .foregroundStyle(cost.isOptional ? .secondary : .primary)
                }
                .font(.subheadline)
            }
            if required.count > 1 {
                Divider()
                HStack {
                    Text("Total").fontWeight(.semibold)
                    Spacer()
                    Text(euros(total)).fontWeight(.semibold).monospacedDigit()
                }
            }
        }
    }

    private func doneBar(_ progress: StepProgress) -> some View {
        HStack {
            if let done = progress.done {
                DatePicker("Done on", selection: Binding(
                    get: { done.date() },
                    set: { store.markDone(step.id, on: Day(date: $0)) }
                ), displayedComponents: .date)
                .font(.subheadline)
                Button("Undo") { store.markUndone(step.id) }
                    .buttonStyle(.bordered)
            } else {
                Button {
                    store.markDone(step.id)
                } label: {
                    Label("Mark as done", systemImage: "checkmark")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
        }
        .padding()
        .background(.bar)
    }

    private var reportURL: URL? {
        var c = URLComponents()
        c.scheme = "mailto"
        c.path = "contact@tunasahin.com"
        c.queryItems = [URLQueryItem(name: "subject", value: "Pratica \(store.content.version): \(step.id)")]
        return c.url
    }
}

extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
