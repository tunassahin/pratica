import Foundation

/// The guide itself: phases and steps, each with official sources. Bundled as content.json, so the app
/// works offline and every user sees the same checked text.
struct Content: Codable, Sendable {
    let version: String
    let checked: String
    let phases: [Phase]
    let steps: [Step]

    static func load(bundle: Bundle = .main) -> Content {
        guard let url = bundle.url(forResource: "content", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let content = try? JSONDecoder().decode(Content.self, from: data) else {
            fatalError("content.json is missing or invalid")
        }
        return content
    }

    func step(_ id: String) -> Step? {
        steps.first { $0.id == id }
    }

    func phase(_ id: String) -> Phase? {
        phases.first { $0.id == id }
    }

    var checkedDay: Day? {
        Day(iso: checked)
    }
}

struct Phase: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let blurb: String
}

struct Step: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let phase: String
    let title: String
    let summary: String
    let how: [String]
    let documents: [String]
    let costs: [Cost]
    let place: String
    let deadline: DeadlineRule
    let conditions: [String]
    let sources: [Source]

    enum CodingKeys: String, CodingKey {
        case id, phase, title, summary, how, documents, costs, deadline, conditions, sources
        case place = "where"
    }
}

struct Cost: Codable, Hashable, Sendable {
    let label: String
    let amount: Double
    let isOptional: Bool

    enum CodingKeys: String, CodingKey {
        case label, amount
        case isOptional = "optional"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        label = try c.decode(String.self, forKey: .label)
        amount = try c.decode(Double.self, forKey: .amount)
        isOptional = try c.decodeIfPresent(Bool.self, forKey: .isOptional) ?? false
    }
}

struct DeadlineRule: Codable, Hashable, Sendable {
    let rule: String
    let days: Int?
    let step: String?
    let note: String
}

struct Source: Codable, Hashable, Sendable {
    let title: String
    let url: String
}
