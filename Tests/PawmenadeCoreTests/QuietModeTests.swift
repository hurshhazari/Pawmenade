import PawmenadeCore
import XCTest

final class QuietModeTests: XCTestCase {
    private let start = Date(timeIntervalSinceReferenceDate: 0)

    func testLastsAnHour() {
        var quiet = QuietMode()
        XCTAssertFalse(quiet.isActive(at: start))
        quiet.start(at: start)
        XCTAssertTrue(quiet.isActive(at: start))
        XCTAssertTrue(quiet.isActive(at: start.addingTimeInterval(3599)))
        XCTAssertFalse(quiet.isActive(at: start.addingTimeInterval(3600)))
    }

    func testStopsEarly() {
        var quiet = QuietMode()
        quiet.start(at: start)
        quiet.stop()
        XCTAssertFalse(quiet.isActive(at: start))
    }

    func testContinuesFromASavedEndDate() {
        let quiet = QuietMode(endsAt: start.addingTimeInterval(600))
        XCTAssertTrue(quiet.isActive(at: start))
        XCTAssertFalse(quiet.isActive(at: start.addingTimeInterval(601)))
    }

    func testIgnoresAnEndDateTooFarAway() {
        XCTAssertFalse(QuietMode(endsAt: start.addingTimeInterval(86_400)).isActive(at: start))
    }
}
