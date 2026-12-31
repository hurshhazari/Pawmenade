import DogPetCore
import XCTest

final class DogTests: XCTestCase {
    /// SplitMix64, so that every run makes the same choices.
    private struct SeededRandom: RandomNumberGenerator {
        var state: UInt64 = 1
        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
    }

    private let span: ClosedRange<CGFloat> = 300...900
    private var dog = Dog(x: 600, size: 96, walkSpeed: 90, napAfterSeconds: 120)
    private var random = SeededRandom()

    private func step(span: ClosedRange<CGFloat>? = nil, mode: Dog.Mode = .free, idleSeconds: Double = 0) {
        dog.update(elapsed: 1.0 / 30, span: span ?? self.span, mode: mode, idleSeconds: idleSeconds, using: &random)
    }

    private func run(seconds: Double, span: ClosedRange<CGFloat>? = nil, mode: Dog.Mode = .free, idleSeconds: Double = 0) {
        for _ in 0..<Int(seconds * 30) { step(span: span, mode: mode, idleSeconds: idleSeconds) }
    }

    func testRestsThenWalksAndNeverLeavesTheDock() {
        var walked = 0, sat = 0, lowest = dog.x, highest = dog.x
        for _ in 0..<(30 * 600) {
            step()
            if dog.pose == .walk { walked += 1 } else { sat += 1 }
            lowest = min(lowest, dog.x)
            highest = max(highest, dog.x)
        }
        XCTAssertGreaterThan(walked, 1000)
        XCTAssertGreaterThan(sat, 1000)
        XCTAssertGreaterThanOrEqual(lowest, 348)
        XCTAssertLessThanOrEqual(highest, 852)
        XCTAssertGreaterThan(highest - lowest, 350, "should use most of the Dock")
    }

    func testFacesTheWayItWalks() {
        for _ in 0..<(30 * 120) {
            let before = dog.x
            step()
            if dog.x != before { XCTAssertEqual(dog.facingLeft, dog.x < before) }
        }
    }

    func testWalksBackWhenTheDockShrinks() {
        dog = Dog(x: 852, size: 96, walkSpeed: 90, napAfterSeconds: 120)
        step(span: 350...850)
        XCTAssertEqual(dog.pose, .walk)
        run(seconds: 1, span: 350...850)
        XCTAssertEqual(dog.x, 802)
    }

    func testMovesFullyOntoTheDockWhenItGrows() {
        dog = Dog(x: 852, size: 96, walkSpeed: 90, napAfterSeconds: 120)
        dog.size = 144
        run(seconds: 1)
        XCTAssertEqual(dog.x, 828)
    }

    func testJumpsToADockOnAnotherScreen() {
        step(span: -1500 ... -500)
        XCTAssertEqual(dog.x, -548)
    }

    func testSitsStillWhenThereIsNoRoomToWalk() {
        run(seconds: 60, span: 580...620)
        XCTAssertEqual(dog.x, 600)
        XCTAssertEqual(dog.pose, .sit)
        XCTAssertFalse(dog.isMoving)
    }

    func testNapsWhenIdleAndWakesOnInput() {
        run(seconds: 1, idleSeconds: 121)
        XCTAssertEqual(dog.pose, .sleep)
        run(seconds: 0.1)
        XCTAssertEqual(dog.pose, .sit)
    }

    func testFocusCutsAStrollShortAndKeepsTheDogAsleep() {
        while dog.pose != .walk { step() }
        step(mode: .focus)
        XCTAssertEqual(dog.pose, .sleep)
        let x = dog.x
        run(seconds: 600, mode: .focus)
        XCTAssertEqual(dog.pose, .sleep)
        XCTAssertEqual(dog.x, x)
    }

    func testDroppedDogGoesBackToSleepDuringFocus() {
        dog.carry(to: CGPoint(x: 500, y: 400), ground: 50, span: span)
        dog.drop()
        run(seconds: 2, mode: .focus)
        XCTAssertEqual(dog.pose, .sleep)
    }

    func testWalksMoreOnABreakEvenWhenIdle() {
        func walkingSteps(_ mode: Dog.Mode) -> Int {
            (0..<(30 * 300)).filter { _ in
                step(mode: mode, idleSeconds: mode == .onBreak ? 999 : 0)
                return dog.pose == .walk
            }.count
        }
        let usual = walkingSteps(.free)
        XCTAssertGreaterThan(walkingSteps(.onBreak), usual * 3 / 2)
    }

    func testHopLeavesTheGroundAndLands() {
        dog.hop()
        XCTAssertTrue(dog.isMoving)
        run(seconds: 0.2)
        XCTAssertGreaterThan(dog.height, 0)
        run(seconds: 1)
        XCTAssertTrue(dog.isOnGround)
    }

    func testCarriedDogStaysOnTheDockAndFallsWhenDropped() {
        dog.carry(to: CGPoint(x: -300, y: 400), ground: 50, span: span)
        run(seconds: 1)
        XCTAssertEqual(dog.x, 348)
        XCTAssertEqual(dog.height, 302)
        XCTAssertFalse(dog.isOnGround)

        dog.drop()
        run(seconds: 2)
        XCTAssertTrue(dog.isOnGround)
    }
}
