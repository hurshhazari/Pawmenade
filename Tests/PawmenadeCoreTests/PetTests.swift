import PawmenadeCore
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

    private func dock(_ span: ClosedRange<CGFloat>) -> Walkway {
        Walkway(screen: 1, frame: CGRect(x: -2_000, y: 0, width: 12_000, height: 1_000), span: span, y: 50)
    }

    private func step(span: ClosedRange<CGFloat>? = nil, mode: Pet.Mode = .free, idleSeconds: Double = 0) {
        pet.update(elapsed: 1.0 / 30, walkways: [dock(span ?? self.span)], mode: mode, idleSeconds: idleSeconds, using: &random)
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

    func testWalksBackOntoAShorterDockEvenDuringFocus() {
        pet = Pet(x: 852, size: 96, profile: .misty)
        run(seconds: 3, span: 350...850, mode: .focus)
        XCTAssertEqual(pet.x, 802)
        XCTAssertEqual(pet.pose, .sleep)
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
        pet.carry(to: CGPoint(x: 500, y: 400), walkways: [dock(span)])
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
        pet.carry(to: CGPoint(x: -300, y: 400), walkways: [dock(span)])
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
                pet.update(elapsed: 0.1, walkways: [dock(0...10_000)], mode: .free, idleSeconds: 0, using: &random)
            }
            let start = pet.x
            pet.update(elapsed: 0.1, walkways: [dock(0...10_000)], mode: .free, idleSeconds: 0, using: &random)
            XCTAssertEqual(abs(pet.x - start), profile.walkSpeed * 0.16, accuracy: 0.001, profile.name)
        }
    }

    // MARK: Pets together

    private func stepTogether(_ pets: inout [Pet], span: ClosedRange<CGFloat>, mode: Pet.Mode = .free) {
        for index in pets.indices {
            let others = pets.indices.filter { $0 != index }.map { pets[$0] }
            pets[index].update(elapsed: 1.0 / 30, walkways: [dock(span)], others: others, mode: mode, idleSeconds: 0, using: &random)
        }
    }

    private func smallestGap(_ pets: [Pet]) -> CGFloat {
        let places = pets.map(\.x).sorted()
        return zip(places.dropFirst(), places).map { $0 - $1 }.min()!
    }

    private func threePets(at x: CGFloat) -> [Pet] {
        PetProfile.all.prefix(3).map { Pet(x: x, size: 96, profile: $0) }
    }

    func testRestingPetsDoNotOverlap() {
        var pets = threePets(at: 600)
        for _ in 0..<(30 * 1200) {
            stepTogether(&pets, span: 0...1200)
            if !pets.contains(where: \.isMoving) { XCTAssertGreaterThan(smallestGap(pets), 95.9) }
        }
    }

    func testPetsDoNotSleepOnTopOfEachOtherWhenFocusStarts() {
        for _ in 0..<200 {
            var pets = threePets(at: 600)
            for _ in 0..<Int.random(in: 1...900, using: &random) { stepTogether(&pets, span: 0...1200) }
            for _ in 0..<(30 * 30) { stepTogether(&pets, span: 0...1200, mode: .focus) }
            XCTAssertTrue(pets.allSatisfy { $0.pose == .sleep })
            XCTAssertGreaterThan(smallestGap(pets), 95.9)
        }
    }

    func testPetsSettleOnADockTooShortForAll() {
        for width in stride(from: 50, through: 400, by: 25) {
            var pets = threePets(at: CGFloat(width) / 2)
            for _ in 0..<(30 * 30) { stepTogether(&pets, span: 0...CGFloat(width), mode: .focus) }
            XCTAssertFalse(pets.contains(where: \.isMoving), "width \(width)")
            if width > 150 { XCTAssertGreaterThan(smallestGap(pets), 10, "width \(width)") }
        }
    }
}
