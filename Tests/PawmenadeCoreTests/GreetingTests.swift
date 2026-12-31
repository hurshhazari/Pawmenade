import PawmenadeCore
import XCTest

final class GreetingTests: XCTestCase {
    func testGreetingChangesAtTheRightHours() {
        let expected = [
            0: "Bed time...", 4: "Bed time...",
            5: "Good morning!", 11: "Good morning!",
            12: "Lunch time?", 13: "Lunch time?",
            14: "Walk break?", 17: "Walk break?",
            18: "Dinner soon?", 21: "Dinner soon?",
            22: "Bed time...", 23: "Bed time...",
        ]
        for (hour, text) in expected {
            XCTAssertEqual(greeting(forHour: hour), text, "hour \(hour)")
        }
    }
}
