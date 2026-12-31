@testable import PawmenadeCore
import XCTest

final class UpdateRateTests: XCTestCase {
    private static let screen = CGRect(x: 0, y: 0, width: 1512, height: 982)
    private let ground = Walkway(screen: 1, frame: screen, span: 300...1200, y: 70)
    private var pet = Pet(x: 750, size: 96, profile: .misty)
    private var random = SystemRandomNumberGenerator()

    /// The interval for `pet` after one update.
    private func intervalAfterUpdate() -> Double {
        pet.update(elapsed: 1.0 / 30, walkways: [ground], mode: .free, idleSeconds: 0, using: &random)
        return interval(pets: [pet])
    }

    private func interval(isHidden: Bool = false, isMoving: Bool = false, pets: [Pet] = [], hasHiddenDock: Bool = false,
                          idleSeconds: Double = 0) -> Double {
        UpdateRate.interval(isHidden: isHidden, isMoving: isMoving, pets: pets, hasHiddenDock: hasHiddenDock, idleSeconds: idleSeconds)
    }

    func testEachStateHasItsOwnRate() {
        XCTAssertEqual(interval(), UpdateRate.resting)
        XCTAssertEqual(interval(isMoving: true), UpdateRate.moving)
    }

    func testHiddenPetsAlwaysGetTheSlowestRate() {
        XCTAssertEqual(interval(isHidden: true), UpdateRate.hidden)
        XCTAssertEqual(interval(isHidden: true, isMoving: true, hasHiddenDock: true), UpdateRate.hidden)
        pet.run(to: 1_000)
        _ = intervalAfterUpdate()
        XCTAssertEqual(interval(isHidden: true, pets: [pet]), UpdateRate.hidden)
    }

    func testTheFocusTimerChangesPhaseWhileHidden() {
        var timer = PomodoroTimer(focusMinutes: 1, breakMinutes: 1)
        let start = Date()
        timer.startFocus(at: start)
        let updates = (1...12).map { timer.update(now: start.addingTimeInterval(Double($0) * UpdateRate.hidden)) }
        XCTAssertEqual(updates.firstIndex(of: true), 11)
        XCTAssertEqual(timer.phase, .onBreak)
    }

    func testACalmWalkIsSlowerThanOtherMovement() {
        XCTAssertEqual(intervalAfterUpdate(), UpdateRate.resting)

        pet.go(to: 1_000)
        XCTAssertEqual(intervalAfterUpdate(), UpdateRate.strolling)
        XCTAssertEqual(interval(isMoving: true, pets: [pet]), UpdateRate.moving, "a toy moves")
        var hopping = Pet(x: 400, size: 96, profile: .misty)
        hopping.hop()
        XCTAssertEqual(interval(pets: [pet, hopping]), UpdateRate.moving, "another pet hops")

        pet.run(to: 1_000)
        XCTAssertEqual(intervalAfterUpdate(), UpdateRate.moving)
        pet.go(to: 1_000)
        pet.hop()
        XCTAssertEqual(intervalAfterUpdate(), UpdateRate.moving)
        pet.carry(to: CGPoint(x: 600, y: 400), walkways: [ground])
        XCTAssertEqual(interval(pets: [pet]), UpdateRate.moving)
    }

    func testARestingPetDoesNotLeapWhenItStartsToWalk() {
        var walks = 0
        for _ in 0..<20_000 {
            let (before, wasWalking) = (pet.x, pet.pose == .walk)
            pet.update(elapsed: interval(pets: [pet]), walkways: [ground], mode: .free, idleSeconds: 0, using: &random)
            if !wasWalking && pet.pose == .walk { walks += 1 }
            XCTAssertLessThan(abs(pet.x - before), 5)
        }
        XCTAssertGreaterThan(walks, 10)

        // Another pet sits down in its place.
        pet = Pet(x: 750, size: 96, profile: .misty)
        pet.update(elapsed: UpdateRate.resting, walkways: [ground], others: [Pet(x: 760, size: 96, profile: .misty)],
                   mode: .focus, idleSeconds: 0, using: &random)
        XCTAssertEqual(pet.x, 747, accuracy: 0.01)
    }

    func testWatchesAHiddenDockOnlyAfterRecentInput() {
        XCTAssertEqual(interval(hasHiddenDock: true, idleSeconds: 1), UpdateRate.watchingDock)
        XCTAssertEqual(interval(hasHiddenDock: true, idleSeconds: 3), UpdateRate.resting)
        XCTAssertEqual(interval(isMoving: true, hasHiddenDock: true, idleSeconds: 3), UpdateRate.moving)
    }
}
