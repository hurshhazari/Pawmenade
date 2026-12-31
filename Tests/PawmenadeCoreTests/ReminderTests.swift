import PawmenadeCore
import XCTest

final class ReminderTests: XCTestCase {
    private let start = Date(timeIntervalSinceReferenceDate: 0)
    private var schedule = ReminderSchedule()

    private func reminder(_ text: String, minutes: Int = 60) -> Reminder {
        var reminder = Reminder()
        reminder.text = text
        reminder.minutes = minutes
        return reminder
    }

    /// Updates the schedule and returns the text of the reminder that appears.
    private func shown(at minutes: Double, _ reminders: [Reminder], canShow: Bool = true) -> String? {
        schedule.update(now: start.addingTimeInterval(minutes * 60), reminders: reminders, canShow: canShow)?.text
    }

    func testAppearsAfterEachInterval() {
        let water = [reminder("Water")]
        XCTAssertNil(shown(at: 0, water))
        XCTAssertNil(shown(at: 59.9, water))
        XCTAssertEqual(shown(at: 60, water), "Water")
        XCTAssertNil(shown(at: 119.9, water))
        XCTAssertEqual(shown(at: 120, water), "Water")
    }

    func testAHeldReminderAppearsOnceAndThenWaitsAFullInterval() {
        let water = [reminder("Water")]
        XCTAssertNil(shown(at: 0, water))
        for minute in 1...290 { XCTAssertNil(shown(at: Double(minute), water, canShow: false)) }
        XCTAssertEqual(shown(at: 290, water), "Water")
        XCTAssertNil(shown(at: 291, water))
        XCTAssertNil(shown(at: 349.9, water))
        XCTAssertEqual(shown(at: 350, water), "Water")
    }

    func testAppearsOnceAfterTheMacSleeps() {
        let water = [reminder("Water")]
        XCTAssertNil(shown(at: 0, water))
        XCTAssertEqual(shown(at: 240, water), "Water")
        XCTAssertNil(shown(at: 241, water))
    }

    func testTheOneDueFirstAppearsFirstAndTheNextWaits() {
        let both = [reminder("Stretch", minutes: 10), reminder("Water", minutes: 5)]
        XCTAssertNil(shown(at: 0, both))
        XCTAssertNil(shown(at: 20, both, canShow: false))
        XCTAssertEqual(shown(at: 20, both), "Water")
        XCTAssertNil(shown(at: 20 + 19.0 / 60, both))
        XCTAssertEqual(shown(at: 20 + 20.0 / 60, both), "Stretch")
    }

    func testANewIntervalStartsAgainButNewTextDoesNot() {
        var water = reminder("Water")
        XCTAssertNil(shown(at: 0, [water]))
        water.text = "Tea"
        XCTAssertNil(shown(at: 30, [water]))
        XCTAssertEqual(shown(at: 60, [water]), "Tea")
        water.minutes = 30
        XCTAssertNil(shown(at: 80, [water]))
        XCTAssertNil(shown(at: 109, [water]))
        XCTAssertEqual(shown(at: 110, [water]), "Tea")
    }

    func testSwitchingOnStartsAgain() {
        var water = reminder("Water")
        XCTAssertNil(shown(at: 0, [water]))
        water.isOn = false
        for minute in [30.0, 60, 500] { XCTAssertNil(shown(at: minute, [water])) }
        water.isOn = true
        XCTAssertNil(shown(at: 501, [water]))
        XCTAssertEqual(shown(at: 561, [water]), "Water")
    }

    func testADeletedReminderIsForgotten() {
        let water = [reminder("Water")]
        XCTAssertNil(shown(at: 0, water))
        XCTAssertNil(shown(at: 60, []))
        XCTAssertNil(shown(at: 61, water))
    }

    func testAnEmptyReminderNeverAppears() {
        let empty = [reminder(""), reminder(" \n ")]
        XCTAssertNil(shown(at: 0, empty))
        XCTAssertNil(shown(at: 60, empty))
    }

    func testMovingTheClockBackStartsTheIntervalAgain() {
        let water = [reminder("Water")]
        XCTAssertNil(shown(at: 0, water))
        XCTAssertEqual(shown(at: 60, water), "Water")
        XCTAssertNil(shown(at: -1000, water))
        XCTAssertEqual(shown(at: -940, water), "Water")
    }

    func testTextIsTidied() {
        XCTAssertEqual(reminder("  Drink\nwater \n").cleanText, "Drink water")
        XCTAssertEqual(reminder(String(repeating: "👩‍👩‍👧", count: 50)).cleanText, String(repeating: "👩‍👩‍👧", count: 40))
        XCTAssertEqual(reminder(String(repeating: "a", count: 39) + " b").cleanText, String(repeating: "a", count: 39))
    }
}
