import DogPetCore
import XCTest

final class PetTests: XCTestCase {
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
    private var pet = Pet(x: 600, size: 96, profile: .misty)
    private var random = SeededRandom()

    private func step(span: ClosedRange<CGFloat>? = nil, mode: Pet.Mode = .free, idleSeconds: Double = 0) {
        pet.update(elapsed: 1.0 / 30, span: span ?? self.span, mode: mode, idleSeconds: idleSeconds, using: &random)
    }

    private func run(seconds: Double, span: ClosedRange<CGFloat>? = nil, mode: Pet.Mode = .free, idleSeconds: Double = 0) {
        for _ in 0..<Int(seconds * 30) { step(span: span, mode: mode, idleSeconds: idleSeconds) }
    }

    func testRestsThenWalksAndNeverLeavesTheDock() {
        var walked = 0, sat = 0, lowest = pet.x, highest = pet.x
        for _ in 0..<(30 * 600) {
            step()
            if pet.pose == .walk { walked += 1 } else { sat += 1 }
            lowest = min(lowest, pet.x)
            highest = max(highest, pet.x)
        }
        XCTAssertGreaterThan(walked, 1000)
        XCTAssertGreaterThan(sat, 1000)
        XCTAssertGreaterThanOrEqual(lowest, 348)
        XCTAssertLessThanOrEqual(highest, 852)
        XCTAssertGreaterThan(highest - lowest, 350, "should use most of the Dock")
    }

    func testFacesTheWayItWalks() {
        for _ in 0..<(30 * 120) {
            let before = pet.x
            step()
            if pet.x != before { XCTAssertEqual(pet.facingLeft, pet.x < before) }
        }
    }

    func testWalksBackWhenTheDockShrinks() {
        pet = Pet(x: 852, size: 96, profile: .misty)
        step(span: 350...850)
        XCTAssertEqual(pet.pose, .walk)
        run(seconds: 1, span: 350...850)
        XCTAssertEqual(pet.x, 802)
    }

    func testMovesFullyOntoTheDockWhenItGrows() {
        pet = Pet(x: 852, size: 96, profile: .misty)
        pet.size = 144
        run(seconds: 1)
        XCTAssertEqual(pet.x, 828)
    }

    func testJumpsToADockOnAnotherScreen() {
        step(span: -1500 ... -500)
        XCTAssertEqual(pet.x, -548)
    }

    func testSitsStillWhenThereIsNoRoomToWalk() {
        run(seconds: 60, span: 580...620)
        XCTAssertEqual(pet.x, 600)
        XCTAssertEqual(pet.pose, .sit)
        XCTAssertFalse(pet.isMoving)
    }

    func testNapsWhenIdleAndWakesOnInput() {
        run(seconds: 1, idleSeconds: 121)
        XCTAssertEqual(pet.pose, .sleep)
        run(seconds: 0.1)
        XCTAssertEqual(pet.pose, .sit)
    }

    func testFocusCutsAStrollShortAndKeepsTheDogAsleep() {
        while pet.pose != .walk { step() }
        step(mode: .focus)
        XCTAssertEqual(pet.pose, .sleep)
        let x = pet.x
        run(seconds: 600, mode: .focus)
        XCTAssertEqual(pet.pose, .sleep)
        XCTAssertEqual(pet.x, x)
    }

    func testDroppedDogGoesBackToSleepDuringFocus() {
        pet.carry(to: CGPoint(x: 500, y: 400), ground: 50, span: span)
        pet.drop()
        run(seconds: 2, mode: .focus)
        XCTAssertEqual(pet.pose, .sleep)
    }

    func testWalksMoreOnABreakEvenWhenIdle() {
        func walkingSteps(_ mode: Pet.Mode) -> Int {
            (0..<(30 * 300)).filter { _ in
                step(mode: mode, idleSeconds: mode == .onBreak ? 999 : 0)
                return pet.pose == .walk
            }.count
        }
        let usual = walkingSteps(.free)
        XCTAssertGreaterThan(walkingSteps(.onBreak), usual * 3 / 2)
    }

    func testHopLeavesTheGroundAndLands() {
        pet.hop()
        XCTAssertTrue(pet.isMoving)
        run(seconds: 0.2)
        XCTAssertGreaterThan(pet.height, 0)
        run(seconds: 1)
        XCTAssertTrue(pet.isOnGround)
    }

    func testCarriedDogStaysOnTheDockAndFallsWhenDropped() {
        pet.carry(to: CGPoint(x: -300, y: 400), ground: 50, span: span)
        run(seconds: 1)
        XCTAssertEqual(pet.x, 348)
        XCTAssertEqual(pet.height, 302)
        XCTAssertFalse(pet.isOnGround)

        pet.drop()
        run(seconds: 2)
        XCTAssertTrue(pet.isOnGround)
    }

    func testEachPetWalksAtItsOwnSpeed() {
        var random = SystemRandomNumberGenerator()
        for profile in PetProfile.all {
            var pet = Pet(x: 5_000, size: 96, profile: profile)
            pet.speedMultiplier = 1.6
            while pet.pose != .walk {
                pet.update(elapsed: 0.1, span: 0...10_000, mode: .free, idleSeconds: 0, using: &random)
            }
            let start = pet.x
            pet.update(elapsed: 0.1, span: 0...10_000, mode: .free, idleSeconds: 0, using: &random)
            XCTAssertEqual(abs(pet.x - start), profile.walkSpeed * 0.16, accuracy: 0.001, profile.name)
        }
    }
}
