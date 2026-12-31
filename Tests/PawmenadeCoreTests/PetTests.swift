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

    // MARK: Strokes, throws and zoomies

    func testAStrokeStopsAWalkAndPleasesTheDog() {
        while pet.pose != .walk { step() }
        XCTAssertEqual(pet.stroke(), "♥")
        step()
        XCTAssertEqual(pet.pose, .happy)
        XCTAssertTrue(pet.isMoving)
        run(seconds: 3)
        XCTAssertNotEqual(pet.pose, .happy)
        for _ in 0..<50 { XCTAssertEqual(pet.stroke(), "♥") }
    }

    func testNeptuneHasHadEnoughAfterThreeStrokesButForgets() {
        pet = Pet(x: 400, size: 96, profile: PetProfile.find("neptune")!)
        for _ in 0..<2 {
            XCTAssertEqual((0..<4).map { _ in pet.stroke() }, ["Purr...", "Purr...", "Purr...", "..."])
            let start = pet.x
            run(seconds: 2)
            XCTAssertGreaterThan(abs(pet.x - start), 100, "walks off")
            run(seconds: 60)
            while !pet.isOnGround || pet.pose == .walk { step() }
        }
    }

    func testAStrokeDoesNotWakeANappingDog() {
        run(seconds: 1, mode: .focus)
        XCTAssertEqual(pet.stroke(), "♥")
        step(mode: .focus)
        XCTAssertEqual(pet.pose, .sleep)
    }

    func testAThrownDogBouncesAndStaysOnTheDockAndTheScreen() {
        for speed in [CGVector(dx: 3_000, dy: 3_000), CGVector(dx: -3_000, dy: 500), CGVector(dx: 700, dy: -900), CGVector(dx: 0, dy: 5_000)] {
            for height in [98, 400, 990] as [CGFloat] {
                pet.carry(to: CGPoint(x: 600, y: height), walkways: [dock(span)])
                pet.drop(speed: speed)
                var landings = 0, wasOnGround = false
                for _ in 0..<(30 * 8) {
                    step(mode: .focus)
                    XCTAssertTrue((348...852).contains(pet.x))
                    XCTAssertLessThanOrEqual(50 + pet.height + 96, 1_000)
                    if pet.height == 0 && !wasOnGround { landings += 1 }
                    wasOnGround = pet.height == 0
                }
                XCTAssertGreaterThan(landings, 0)
                XCTAssertEqual(pet.pose, .sleep)
                XCTAssertFalse(pet.isMoving)
            }
        }
    }

    func testAGentleDropGoesStraightDown() {
        pet.carry(to: CGPoint(x: 600, y: 500), walkways: [dock(span)])
        pet.drop(speed: CGVector(dx: 200, dy: 0))
        while !pet.isOnGround { step(mode: .focus) }
        step(mode: .focus)
        XCTAssertEqual(pet.x, 600)
        XCTAssertEqual(pet.height, 0)
        XCTAssertEqual(pet.pose, .sleep)
    }

    func testPickingUpAThrownDogStopsIt() {
        pet.carry(to: CGPoint(x: 600, y: 500), walkways: [dock(span)])
        pet.drop(speed: CGVector(dx: 1_000, dy: 500))
        run(seconds: 0.2)
        pet.carry(to: CGPoint(x: 500, y: 500), walkways: [dock(span)])
        run(seconds: 1)
        XCTAssertEqual(pet.x, 500)
        XCTAssertEqual(pet.height, 402)
    }

    func testZoomiesReachBothEndsThenStop() {
        pet.startZoomies()
        XCTAssertTrue(pet.isMoving)
        var ends = Set<CGFloat>(), ran = 0
        for _ in 0..<(30 * 10) {
            step()
            if pet.isRunning { ran += 1 }
            if pet.x == 348 || pet.x == 852 { ends.insert(pet.x) }
        }
        XCTAssertEqual(ends, [348, 852])
        XCTAssertGreaterThan(ran, 60)
        XCTAssertFalse(pet.isRunning)
    }

    func testFocusShortDocksAndHandsStopZoomies() {
        pet.startZoomies()
        run(seconds: 0.5)
        run(seconds: 0.1, mode: .focus)
        XCTAssertEqual(pet.pose, .sleep)
        run(seconds: 1)
        XCTAssertFalse(pet.isRunning)

        pet.startZoomies()
        run(seconds: 0.5)
        pet.carry(to: CGPoint(x: 600, y: 300), walkways: [dock(span)])
        pet.drop()
        run(seconds: 2)
        XCTAssertFalse(pet.isRunning)

        pet.startZoomies()
        for _ in 0..<60 {
            step(span: 550...700)
            XCTAssertFalse(pet.isRunning)
        }
    }

    func testPlayfulPetsSometimesDashByThemselves() {
        func dashes(isPlayful: Bool) -> Int {
            var count = 0
            for _ in 0..<(30 * 3_600) {
                pet.update(elapsed: 1.0 / 30, walkways: [dock(span)], isPlayful: isPlayful, mode: .free, idleSeconds: 0, using: &random)
                if pet.isRunning { count += 1 }
            }
            return count
        }
        XCTAssertGreaterThan(dashes(isPlayful: true), 0)
        run(seconds: 10)
        XCTAssertEqual(dashes(isPlayful: false), 0)
    }

    // MARK: Rest and nap settings

    /// How long the pet sits before its first stroll.
    private func firstRest(multiplier: Double, mode: Pet.Mode = .free) -> Double {
        pet = Pet(x: 600, size: 96, profile: .misty)
        pet.restMultiplier = multiplier
        run(seconds: 0.1, mode: mode)
        while pet.pose != .walk { step(mode: mode) }   // the first rest is the same for all
        while pet.pose == .walk { step(mode: mode) }
        var seconds = 0.0
        while pet.pose != .walk && seconds < 100 { step(mode: mode); seconds += 1.0 / 30 }
        return seconds
    }

    func testTheRestSettingChangesRestsButNotBreaks() {
        let short = (0..<10).map { _ in firstRest(multiplier: 0.5) }.reduce(0, +)
        let long = (0..<10).map { _ in firstRest(multiplier: 2) }.reduce(0, +)
        XCTAssertGreaterThan(long, short * 2)
        for _ in 0..<10 { XCTAssertLessThan(firstRest(multiplier: 2, mode: .onBreak), 10) }
    }

    func testTheNapSettingChangesTheDelayButNotFocus() {
        for (multiplier, delay) in [(0.5, 60.0), (1, 120), (2, 240)] {
            pet = Pet(x: 600, size: 96, profile: .misty)
            pet.napMultiplier = multiplier
            step(idleSeconds: delay - 1)
            XCTAssertNotEqual(pet.pose, .sleep)
            step(idleSeconds: delay + 1)
            XCTAssertEqual(pet.pose, .sleep)
            pet = Pet(x: 600, size: 96, profile: .misty)
            pet.napMultiplier = multiplier
            step(mode: .focus)
            XCTAssertEqual(pet.pose, .sleep)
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

    private static let mixedSizes: [[CGFloat]] = [[48, 96, 144], [144, 48, 96], [144, 144, 48], [48, 144, 48]]

    private func pets(sizes: [CGFloat], at x: CGFloat) -> [Pet] {
        zip(PetProfile.all, sizes).map { Pet(x: x, size: $1, profile: $0) }
    }

    /// The space between the edges of neighbouring pets.
    private func smallestSpace(_ pets: [Pet]) -> CGFloat {
        let pets = pets.sorted { $0.x < $1.x }
        return zip(pets, pets.dropFirst()).map { $1.x - $0.x - ($0.size + $1.size) / 2 }.min()!
    }

    func testRestingPetsOfDifferentSizesDoNotOverlap() {
        for sizes in Self.mixedSizes {
            var pets = pets(sizes: sizes, at: 600)
            for _ in 0..<(30 * 300) {
                stepTogether(&pets, span: 0...1200)
                if !pets.contains(where: \.isMoving) { XCTAssertGreaterThan(smallestSpace(pets), -0.1, "\(sizes)") }
            }
        }
    }

    func testPetsOfDifferentSizesSettleOnAnyDock() {
        for sizes in Self.mixedSizes {
            for width in stride(from: 50, through: 700, by: 25) {
                var pets = pets(sizes: sizes, at: CGFloat(width) / 2)
                for _ in 0..<(30 * 30) { stepTogether(&pets, span: 0...CGFloat(width), mode: .focus) }
                XCTAssertFalse(pets.contains(where: \.isMoving), "\(sizes) width \(width)")
            }
        }
    }
}
