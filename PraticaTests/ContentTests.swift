import XCTest
@testable import Pratica

final class ContentTests: XCTestCase {
    let content = Content.load(bundle: .main)

    func testEveryStepHasAPhaseAndOfficialSources() {
        let phases = Set(content.phases.map(\.id))
        for step in content.steps {
            XCTAssertTrue(phases.contains(step.phase), step.id)
            XCTAssertFalse(step.sources.isEmpty, step.id)
            for source in step.sources {
                XCTAssertNotNil(URL(string: source.url), source.url)
                XCTAssertTrue(source.url.hasPrefix("https://"), source.url)
            }
        }
        XCTAssertNotNil(content.checkedDay)
    }

    func testPermitCostsAddUp() throws {
        let step = try XCTUnwrap(content.step("permit-request"))
        let total = step.costs.filter { !$0.isOptional }.reduce(0) { $0 + $1.amount }
        XCTAssertEqual(total, 116.46, accuracy: 0.001)       // 16 + 30 + 70.46 for a permit up to one year
    }

    @MainActor
    func testStoreRoundTripsThroughItsFile() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("pratica-test-\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let a = AppStore(content: content, fileURL: url, today: Day(2027, 9, 20))
        a.profile.arrival = Day(2027, 9, 15)
        a.profile.onboarded = true
        a.markDone("hospitality", on: Day(2027, 9, 16))
        a.toggleDocument("permit-request", "Health insurance policy")
        a.setNote("permit-request", "bring copies")

        let b = AppStore(content: content, fileURL: url, today: Day(2027, 9, 20))
        XCTAssertEqual(b.profile, a.profile)
        XCTAssertEqual(b.progress, a.progress)
        XCTAssertEqual(b.nextUp.first?.id, "permit-request")
        XCTAssertEqual(b.deadline(try XCTUnwrap(content.step("permit-request"))), Day(2027, 9, 24))

        b.eraseAll()
        let c = AppStore(content: content, fileURL: url, today: Day(2027, 9, 20))
        XCTAssertFalse(c.profile.onboarded)
        XCTAssertTrue(c.progress.isEmpty)
    }

    @MainActor
    func testReminderText() {
        XCTAssertTrue(Reminders.message(daysBefore: 7, due: Day(2027, 9, 24)).hasPrefix("Due in 7 days"))
        XCTAssertTrue(Reminders.message(daysBefore: 0, due: Day(2027, 9, 24)).hasPrefix("Due today"))
    }
}
