import Foundation

enum Housing: String, Codable, CaseIterable, Identifiable, Sendable {
    case privateFlat = "private"
    case residence
    case hotel
    case unsure

    var id: String { rawValue }

    var label: String {
        switch self {
        case .privateFlat: "A flat or room from a landlord or friend"
        case .residence: "A university or student residence"
        case .hotel: "A hotel or hostel"
        case .unsure: "Not sure yet"
        }
    }
}

enum HealthChoice: String, Codable, CaseIterable, Identifiable, Sendable {
    case privatePolicy = "private"
    case ssn
    case undecided

    var id: String { rawValue }

    var label: String {
        switch self {
        case .privatePolicy: "A private insurance policy"
        case .ssn: "The national health service (SSN)"
        case .undecided: "Not decided yet"
        }
    }
}

enum Course: String, Codable, CaseIterable, Identifiable, Sendable {
    case bachelor
    case master
    case singleCycle
    case phd
    case other

    var id: String { rawValue }

    var label: String {
        switch self {
        case .bachelor: "Bachelor's (laurea)"
        case .master: "Master's (laurea magistrale)"
        case .singleCycle: "Single-cycle degree"
        case .phd: "PhD"
        case .other: "Other course"
        }
    }
}

/// What the student tells the app. Everything here stays on the device.
struct Profile: Codable, Equatable, Sendable {
    var arrival: Day?
    var permitExpiry: Day?
    var city = ""
    var university = ""
    var housing: Housing = .unsure
    var health: HealthChoice = .undecided
    var course: Course = .bachelor
    var onboarded = false
}

/// The student's progress on one step.
struct StepProgress: Codable, Equatable, Sendable {
    var done: Day?
    var checked: Set<String> = []
    var note = ""
}
