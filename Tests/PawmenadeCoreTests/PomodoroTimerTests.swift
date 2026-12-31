import PawmenadeCore
import XCTest

final class PomodoroTimerTests: XCTestCase {
    private let start = Date(timeIntervalSinceReferenceDate: 0)
    private var timer = PomodoroTimer(focusMinutes: 25, breakMinutes: 5)

    private func minutes(_ count: Double) -> Date { start.addingTimeInterval(count * 60) }

    func testFocusThenBreakThenIdle() {
        XCTAssertFalse(timer.update(now: start))
        timer.startFocus(at: start)
        XCTAssertFalse(timer.update(now: minutes(24.9)))
        XCTAssertEqual(timer.phase, .focus)

        XCTAssertTrue(timer.update(now: minutes(25)))
        XCTAssertEqual(timer.phase, .onBreak)
        XCTAssertFalse(timer.update(now: minutes(29.9)))

        XCTAssertTrue(timer.update(now: minutes(30)))
        XCTAssertEqual(timer.phase, .idle)
        XCTAssertFalse(timer.update(now: minutes(500)))
    }

    func testStopsInEitherPhase() {
        timer.startFocus(at: start)
        timer.stop()
        XCTAssertFalse(timer.update(now: minutes(60)))
        XCTAssertEqual(timer.phase, .idle)

        timer.startFocus(at: start)
        _ = timer.update(now: minutes(25))
        timer.stop()
        XCTAssertFalse(timer.update(now: minutes(60)))
        XCTAssertEqual(timer.phase, .idle)
    }

    func testGivesAFullBreakWhenTheMacSleptThroughTheEndOfFocus() {
        timer.startFocus(at: start)
        XCTAssertTrue(timer.update(now: minutes(180)))
        XCTAssertEqual(timer.phase, .onBreak)
        XCTAssertEqual(timer.minutesLeft(at: minutes(180)), 5)
        XCTAssertFalse(timer.update(now: minutes(184)))
    }

    func testNewTimesStartWithTheNextPhase() {
        timer.startFocus(at: start)
        timer.focusMinutes = 50
        timer.breakMinutes = 10
        XCTAssertEqual(timer.minutesLeft(at: start), 25)
        XCTAssertTrue(timer.update(now: minutes(25)))
        XCTAssertEqual(timer.minutesLeft(at: minutes(25)), 10)
    }

    func testMinutesLeftRoundsUp() {
        XCTAssertEqual(timer.minutesLeft(at: start), 0)
        timer.startFocus(at: start)
        XCTAssertEqual(timer.minutesLeft(at: start), 25)
        XCTAssertEqual(timer.minutesLeft(at: minutes(0.5)), 25)
        XCTAssertEqual(timer.minutesLeft(at: minutes(24.9)), 1)
    }
}
