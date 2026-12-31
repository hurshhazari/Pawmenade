@testable import PawmenadeCore
import XCTest

final class PlayTests: XCTestCase {
    private struct SeededRandom: RandomNumberGenerator {
        var state: UInt64 = 7
        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
    }

    private static let screen = CGRect(x: 0, y: 0, width: 1512, height: 982)
    private var ground = Walkway(screen: 1, frame: screen, span: 300...1200, y: 70)
    private let monitor = Walkway(screen: 2, bottomOf: CGRect(x: -1920, y: -98, width: 1920, height: 1080))
    private var pets: [Pet] = []
    private var play = Play()
    private var random = SeededRandom()
    private var now = Date(timeIntervalSinceReferenceDate: 0)
    private var mode = Pet.Mode.free
    private var hasSurprises = false
    private var said: [Play.Line] = []

    private var walkways: [[Walkway]] { pets.map { _ in [ground, monitor] } }

    private func add(_ id: String, at x: CGFloat) { pets.append(Pet(x: x, size: 96, profile: PetProfile.find(id)!)) }

    private func step() {
        for index in pets.indices {
            let others = pets.indices.filter { $0 != index }.map { pets[$0] }
            pets[index].update(elapsed: 1.0 / 30, walkways: walkways[index], others: others, isPlayful: hasSurprises,
                               mode: mode, idleSeconds: 0, using: &random)
        }
        now += 1.0 / 30
        said += play.update(elapsed: 1.0 / 30, now: now, pets: &pets, walkways: walkways, mode: mode,
                            hasSurprises: hasSurprises, idleSeconds: 0, using: &random)
        for pet in pets where pet.screen == nil {
            XCTAssertTrue((348 - 0.01...1152.01).contains(pet.x), "\(pet.profile.name) left the Dock: \(pet.x)")
        }
        if let toy = play.toy {
            XCTAssertTrue(Self.screen.insetBy(dx: 15.9, dy: 0).contains(CGPoint(x: toy.x, y: max(toy.y, 0))), "\(toy)")
            XCTAssertGreaterThanOrEqual(toy.y, 0)
        }
    }

    /// Steps until `isDone`, or fails after `seconds`.
    private func run(upTo seconds: Double, _ what: String, until isDone: () -> Bool) {
        for _ in 0..<Int(seconds * 30) {
            if isDone() { return }
            step()
        }
        XCTAssertTrue(isDone(), what)
    }

    private func run(seconds: Double) { for _ in 0..<Int(seconds * 30) { step() } }

    // MARK: Treats

    func testOnePetEatsEachTreat() {
        add("misty", at: 400); add("leo", at: 700); add("jupiter", at: 1000)
        for _ in 0..<50 {
            said = []
            play.giveTreat(to: pets, walkways: walkways, using: &random)
            run(upTo: 10, "eaten") { play.toy == nil }
            XCTAssertEqual(said.map(\.text), ["Yum!"])
            XCTAssertEqual(pets.filter(\.isHappy).count, 1)
            run(seconds: 3)
        }
    }

    func testTheFasterPetWinsFromTheSameDistance() {
        var tested = 0
        for _ in 0..<60 {
            pets = []; said = []; play = Play()
            add("misty", at: 400); add("millie", at: 1100)
            play.giveTreat(to: pets, walkways: walkways, using: &random)
            // Within a stride of the middle, and far enough that the treat lands first.
            guard abs(play.toy!.x - 750) < 30 else { continue }
            run(upTo: 10, "eaten") { play.toy == nil }
            XCTAssertEqual(said.last?.pet, 1)
            tested += 1
        }
        XCTAssertGreaterThan(tested, 0)
    }

    func testNeptuneSometimesRefusesAndLeavesTheTreat() {
        var refusals = 0, treats = 0
        for _ in 0..<40 {
            pets = []; said = []; play = Play()
            add("neptune", at: 700)
            play.giveTreat(to: pets, walkways: walkways, using: &random)
            run(upTo: 21, "the treat goes away") { play.toy == nil }
            if said.contains(where: { $0.text == "..." }) { refusals += 1 }
            if said.contains(where: { $0.text == "Yum!" }) { treats += 1 }
        }
        XCTAssertGreaterThan(refusals, 8)
        XCTAssertGreaterThan(treats, 8)
        XCTAssertEqual(refusals + treats, 40)
    }

    func testHeldPetsAndPetsOnAnotherScreenMissTheTreat() {
        add("misty", at: 700); add("millie", at: 700); add("leo", at: 700)
        pets[1].carry(to: CGPoint(x: 700, y: 400), walkways: [ground, monitor])
        pets[2].carry(to: CGPoint(x: -500, y: 0), walkways: [ground, monitor])
        pets[2].drop()
        play.giveTreat(to: pets, walkways: walkways, using: &random)
        run(upTo: 15, "eaten") { play.toy == nil }
        XCTAssertEqual(said, [Play.Line(pet: 0, text: "Yum!")])
        XCTAssertTrue(pets[1].isHeld)
        XCTAssertEqual(pets[2].screen, 2)
    }

    func testFocusEndsAGame() {
        add("misty", at: 400)
        play.giveTreat(to: pets, walkways: walkways, using: &random)
        run(seconds: 0.3)
        mode = .focus
        run(seconds: 5)
        XCTAssertNil(play.toy)
        XCTAssertEqual(pets[0].pose, .sleep)
    }

    // MARK: Fetch

    private func throwBall(from x: CGFloat, speed: CGFloat) {
        play.carryBall(to: CGPoint(x: x, y: 200), walkways: walkways)
        play.dropBall(speed: CGVector(dx: speed, dy: 200))
    }

    func testOneDogBringsTheBallBackAgainAndAgain() {
        add("misty", at: 500); add("millie", at: 700); add("jupiter", at: 1000)
        play.startBall(with: pets, walkways: walkways)
        run(seconds: 2)
        for (x, speed) in [(400, 900), (1100, -900), (400, 300), (1190, 1200), (310, -1200)] as [(CGFloat, CGFloat)] {
            throwBall(from: x, speed: speed)
            var fetchers = Set<Int>()
            run(upTo: 25, "brought back to \(x)") {
                fetchers.formUnion(pets.indices.filter { pets[$0].isHappy })
                return !fetchers.isEmpty
            }
            XCTAssertEqual(fetchers.count, 1)
            XCTAssertFalse(fetchers.contains(2), "cats don't fetch")
            XCTAssertEqual(pets[fetchers.first!].x, min(max(x, 348), 1152), accuracy: 1)
            run(seconds: 3)
            XCTAssertTrue(play.isPlayingBall)
        }
    }

    func testCatsOnlyWatchTheBallAndItGoesAwayInTheEnd() {
        add("jupiter", at: 700)
        play.startBall(with: pets, walkways: walkways)
        run(seconds: 5)
        let place = pets[0].x
        throwBall(from: 900, speed: 700)
        run(seconds: 10)
        XCTAssertEqual(pets[0].x, place)
        XCTAssertFalse(pets[0].facingLeft)
        throwBall(from: 500, speed: -700)
        run(seconds: 10)
        XCTAssertTrue(pets[0].facingLeft)
        XCTAssertFalse(play.toy!.isMoving, "the ball stops rolling")
        run(seconds: 55)
        XCTAssertNil(play.toy)
    }

    func testAPlainDropIsNotAThrow() {
        add("misty", at: 400)
        play.startBall(with: pets, walkways: walkways)
        run(seconds: 1)
        play.carryBall(to: CGPoint(x: 1100, y: 100), walkways: walkways)
        play.dropBall(speed: CGVector(dx: 50, dy: 0))
        run(seconds: 10)
        XCTAssertLessThan(pets[0].x, 900)
    }

    func testPickingUpTheDogDropsTheBall() {
        add("misty", at: 500)
        play.startBall(with: pets, walkways: walkways)
        throwBall(from: 400, speed: 900)
        run(upTo: 15, "carried") { play.toy!.flight.height == 96 * 0.3 && pets[0].isWalking }
        pets[0].carry(to: CGPoint(x: 600, y: 500), walkways: [ground, monitor])
        run(seconds: 3)
        XCTAssertEqual(play.toy!.flight.height, 0)
        pets[0].drop()
        run(seconds: 3)
        XCTAssertTrue(play.isPlayingBall)
    }

    // MARK: Cat crimes

    /// Runs a crime to the end and returns where the mug broke.
    private func commitCrime(from x: CGFloat) -> CGPoint? {
        pets = []; said = []; play = Play()
        add("jupiter", at: x)
        hasSurprises = true
        XCTAssertTrue(play.start(.crime, pets: &pets, walkways: walkways))
        var broke: CGPoint?
        run(upTo: 60, "the mug goes away") {
            if let mug = play.toy, mug.isBroken { broke = CGPoint(x: mug.x, y: mug.y) }
            return play.toy == nil
        }
        XCTAssertEqual(said, [Play.Line(pet: 0, text: "...")])
        return broke
    }

    func testTheMugFallsOffTheNearestEndOfTheDock() {
        let right = commitCrime(from: 1000), left = commitCrime(from: 500)
        XCTAssertEqual(right?.y, 0)
        XCTAssertGreaterThan(right?.x ?? 0, 1200)
        XCTAssertEqual(left?.y, 0)
        XCTAssertLessThan(left?.x ?? 999, 300)
    }

    func testTheMugBreaksWithoutADrop() {
        ground = Walkway(screen: 1, frame: Self.screen, span: 300...1200, y: 0)   // a hidden Dock
        XCTAssertEqual(commitCrime(from: 1000)?.y, 0)
    }

    func testDogsAndShortDocksHaveNoCrime() {
        add("misty", at: 700)
        XCTAssertFalse(play.start(.crime, pets: &pets, walkways: walkways))
        pets = [Pet(x: 400, size: 96, profile: PetProfile.find("jupiter")!)]
        ground = Walkway(screen: 1, frame: Self.screen, span: 300...500, y: 70)
        XCTAssertFalse(play.start(.crime, pets: &pets, walkways: walkways))
    }

    func testTouchingTheCatStopsTheCrime() {
        add("misty", at: 500); add("jupiter", at: 1000)
        hasSurprises = true
        XCTAssertTrue(play.start(.crime, pets: &pets, walkways: walkways))
        play.interrupt(pet: 0)
        XCTAssertNotNil(play.toy, "the dog isn't part of it")
        play.interrupt(pet: 1)
        XCTAssertNil(play.toy)
    }

    // MARK: Friends

    func testAMeetingEndsNoseToNose() {
        for (guest, host) in [("misty", "cymbal"), ("jupiter", "leo"), ("millie", "leo")] {
            pets = []; said = []; play = Play()
            hasSurprises = true
            add(guest, at: 400); add(host, at: 900)
            XCTAssertTrue(play.start(.meeting, pets: &pets, walkways: walkways))
            run(upTo: 20, "\(guest) says something") { !said.isEmpty }
            XCTAssertEqual(pets[1].x - pets[0].x, 96, accuracy: 0.1)
            XCTAssertFalse(pets[0].facingLeft)
            XCTAssertTrue(pets[1].facingLeft)
            XCTAssertEqual(pets[0].isHappy, guest == "misty")
            if guest == "misty" { XCTAssertEqual(said.first?.text, "♥") }
        }
    }

    func testChasesEndWithoutOverlap() {
        var chases = 0
        for _ in 0..<30 {
            pets = []; said = []; play = Play()
            hasSurprises = true
            add("leo", at: 500); add("millie", at: 800)
            XCTAssertTrue(play.start(.meeting, pets: &pets, walkways: walkways))
            run(upTo: 20, "met") { !said.isEmpty }
            run(seconds: 2.2)
            if pets.contains(where: \.isRunning) { chases += 1 }
            hasSurprises = false
            run(seconds: 30)
            if !pets.contains(where: \.isMoving) { XCTAssertGreaterThan(abs(pets[0].x - pets[1].x), 95.9) }
        }
        XCTAssertGreaterThan(chases, 5)
    }

    func testPetsOfDifferentSizesMeetAndChaseWithoutOverlap() {
        var chases = 0
        for seed in 0..<20 {
            pets = []; said = []; play = Play()
            hasSurprises = true
            add("leo", at: 500); add("millie", at: 800)
            pets[seed % 2].size = 144   // the other stays at 96
            XCTAssertTrue(play.start(.meeting, pets: &pets, walkways: walkways))
            run(upTo: 20, "met") { !said.isEmpty }
            XCTAssertEqual(pets[1].x - pets[0].x, 120, accuracy: 0.1)
            run(seconds: 2.2)
            if pets.contains(where: \.isRunning) { chases += 1 }
            hasSurprises = false
            run(seconds: 30)
            if !pets.contains(where: \.isMoving) { XCTAssertGreaterThan(abs(pets[0].x - pets[1].x), 119.9) }
        }
        XCTAssertGreaterThan(chases, 3)
    }

    func testFriendsNapSideBySideWhenFocusStarts() {
        for (second, isFriend) in [("cymbal", true), ("leo", false)] {
            pets = []
            add("misty", at: 400); add(second, at: 1100)
            mode = .free
            run(seconds: 0.5)
            let before = pets.map(\.x)
            play.settleFriends(&pets, walkways: walkways)
            mode = .focus
            run(seconds: 30)
            XCTAssertTrue(pets.allSatisfy { $0.pose == .sleep })
            if isFriend {
                XCTAssertEqual(abs(pets[0].x - pets[1].x), 96, accuracy: 0.1)
            } else {
                XCTAssertEqual(pets.map(\.x), before)
            }
        }
    }

    // MARK: Long runs

    func testSurprisesHappenButNeverGetStuckAndCrimesAreRare() {
        add("misty", at: 400); add("cymbal", at: 700); add("jupiter", at: 1000)
        hasSurprises = true
        var crimes = 0, hadToy = false, toySeconds = 0.0, longestToy = 0.0
        for _ in 0..<(30 * 3_600 * 4) {
            step()
            let hasToy = play.toy != nil
            if hasToy && !hadToy { crimes += 1; toySeconds = 0 }
            if hasToy { toySeconds += 1.0 / 30; longestToy = max(longestToy, toySeconds) }
            hadToy = hasToy
        }
        XCTAssertGreaterThan(crimes, 0)
        XCTAssertLessThanOrEqual(crimes, 4, "at most one an hour")
        XCTAssertLessThan(longestToy, 61)
        XCTAssertGreaterThan(said.filter { $0.text == "♥" }.count, 5)
    }

    func testNoSurprisesWhenTurnedOffOrDuringFocus() {
        add("misty", at: 400); add("cymbal", at: 700); add("jupiter", at: 1000)
        for (mode, hasSurprises) in [(Pet.Mode.free, false), (.focus, true)] {
            (self.mode, self.hasSurprises) = (mode, hasSurprises)
            for _ in 0..<(30 * 1_800) {
                step()
                XCTAssertNil(play.toy)
                XCTAssertFalse(pets.contains(where: \.isRunning))
            }
        }
        XCTAssertEqual(said, [])
    }
}
