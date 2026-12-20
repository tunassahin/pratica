import XCTest
@testable import Pratica

/// The Swift engine must agree with tools/engine.py on every case in fixtures.json.
final class EngineTests: XCTestCase {
    struct Fixture: Decodable {
        struct FProfile: Decodable {
            let arrival: String?
            let permitExpiry: String?
            let housing: String
            let health: String
            let course: String
            let done: [String: String]
        }
        struct Case: Decodable {
            let today: String
            let profile: FProfile
            let plan: [String]
            let deadlines: [String: String]
            let status: [String: String]
            let next: [String]
            let reminders: [String]
        }
        let cases: [Case]
    }

    let content = Content.load(bundle: .main)

    func loadFixtures() throws -> [Fixture.Case] {
        let url = try XCTUnwrap(Bundle(for: EngineTests.self).url(forResource: "fixtures", withExtension: "json"))
        return try JSONDecoder().decode(Fixture.self, from: Data(contentsOf: url)).cases
    }

    func testMatchesPythonReference() throws {
        let cases = try loadFixtures()
        XCTAssertGreaterThanOrEqual(cases.count, 400)
        for (n, c) in cases.enumerated() {
            let today = try XCTUnwrap(Day(iso: c.today))
            var p = Profile()
            p.arrival = c.profile.arrival.flatMap { Day(iso: $0) }
            p.permitExpiry = c.profile.permitExpiry.flatMap { Day(iso: $0) }
            p.housing = try XCTUnwrap(Housing(rawValue: c.profile.housing))
            p.health = try XCTUnwrap(HealthChoice(rawValue: c.profile.health))
            p.course = try XCTUnwrap(Course(rawValue: c.profile.course))
            let done = c.profile.done.compactMapValues { Day(iso: $0) }

            let plan = Engine.plan(content, p, done: done, today: today)
            XCTAssertEqual(plan.map(\.id), c.plan, "case \(n): plan")
            var deadlines: [String: String] = [:]
            var status: [String: String] = [:]
            for s in plan {
                if let d = Engine.deadline(s, p, done: done) { deadlines[s.id] = d.iso }
                status[s.id] = Engine.status(s, p, done: done, today: today).rawValue
            }
            XCTAssertEqual(deadlines, c.deadlines, "case \(n): deadlines")
            XCTAssertEqual(status, c.status, "case \(n): status")
            XCTAssertEqual(Engine.nextUp(content, p, done: done, today: today).map(\.id), c.next, "case \(n): next")
            let reminders = Engine.reminders(content, p, done: done, today: today)
                .map { "\($0.stepID)|\($0.day.iso)|\($0.daysBefore)" }
            XCTAssertEqual(reminders, c.reminders, "case \(n): reminders")
        }
    }

    func testDayRoundTrip() {
        var day = Day(1990, 1, 1)
        while day < Day(2060, 12, 31) {
            let c = day.components
            XCTAssertEqual(Day(c.year, c.month, c.day), day)
            XCTAssertEqual(Day(iso: day.iso), day)
            day = day + 13
        }
        XCTAssertEqual(Day(1970, 1, 1).ordinal, 0)
        XCTAssertEqual(Day(2026, 12, 20).weekday, 6)        // a Sunday
    }

    func testDayMatchesFoundationCalendar() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Europe/Rome")!
        for k in stride(from: 0, to: 30000, by: 37) {
            let day = Day(2000, 1, 1) + k
            let date = day.date(hour: 12, calendar: cal)
            XCTAssertEqual(Day(date: date, calendar: cal), day)
            let weekday = cal.component(.weekday, from: date)          // 1 = Sunday
            XCTAssertEqual((weekday + 5) % 7, day.weekday)
        }
    }

    func testEightWorkingDaysOverChristmas() {
        XCTAssertEqual(Engine.addWorkingDays(Day(2026, 12, 23), 8), Day(2027, 1, 5))
        XCTAssertTrue(Engine.isHoliday(Day(2027, 10, 4)))
        XCTAssertFalse(Engine.isHoliday(Day(2025, 10, 4)))
        XCTAssertTrue(Engine.isHoliday(Day(2027, 3, 29)))          // Easter Monday 2027
    }
}
