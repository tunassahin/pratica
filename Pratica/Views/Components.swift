import SwiftUI

extension Day {
    /// "Thu 24 Sep 2027" style, in the user's locale.
    var long: String { date().formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).year()) }
    var short: String { date().formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)) }
}

extension StepStatus {
    var color: Color {
        switch self {
        case .done: .green
        case .overdue: .red
        case .soon: .orange
        case .upcoming, .open: .secondary
        }
    }

    var symbol: String {
        switch self {
        case .done: "checkmark.circle.fill"
        case .overdue: "exclamationmark.circle.fill"
        case .soon: "clock.fill"
        case .upcoming, .open: "circle"
        }
    }
}

/// "in 4 days", "today", "2 days late".
func relative(_ day: Day, from today: Day) -> String {
    let n = day - today
    switch n {
    case 0: return "today"
    case 1: return "tomorrow"
    case -1: return "1 day late"
    case ..<0: return "\(-n) days late"
    default: return "in \(n) days"
    }
}

struct StatusIcon: View {
    let status: StepStatus

    var body: some View {
        Image(systemName: status.symbol)
            .font(.title3)
            .foregroundStyle(status.color)
            .accessibilityLabel(status.accessibility)
    }
}

extension StepStatus {
    var accessibility: String {
        switch self {
        case .done: "Done"
        case .overdue: "Overdue"
        case .soon: "Due soon"
        case .upcoming: "Upcoming"
        case .open: "Open"
        }
    }
}

struct StepRow: View {
    @Environment(AppStore.self) private var store
    let step: Step

    var body: some View {
        let status = store.status(step)
        HStack(alignment: .top, spacing: 12) {
            StatusIcon(status: status)
            VStack(alignment: .leading, spacing: 3) {
                Text(step.title)
                    .font(.body.weight(.medium))
                    .strikethrough(status == .done, color: .secondary)
                    .foregroundStyle(status == .done ? .secondary : .primary)
                Text(subtitle(status))
                    .font(.subheadline)
                    .foregroundStyle(status == .overdue ? .red : .secondary)
            }
        }
        .padding(.vertical, 2)
    }

    private func subtitle(_ status: StepStatus) -> String {
        if status == .done, let d = store.progress(for: step.id).done {
            return "Done \(d.short)"
        }
        if let d = store.deadline(step) {
            return "Due \(d.short) · \(relative(d, from: store.today))"
        }
        return step.summary
    }
}

/// A rounded panel used on the step page.
struct Panel<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
    }
}

func euros(_ amount: Double) -> String {
    amount.formatted(.currency(code: "EUR"))
}
