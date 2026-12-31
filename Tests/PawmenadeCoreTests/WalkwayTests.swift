import PawmenadeCore
import XCTest

/// A laptop with a Dock, and a monitor on its left that sits a little lower.
final class WalkwayTests: XCTestCase {
    private let laptop = Walkway(screen: 1, frame: CGRect(x: 0, y: 0, width: 1512, height: 982), span: 400...1100, y: 70)
    private let monitor = Walkway(screen: 2, bottomOf: CGRect(x: -1920, y: -98, width: 1920, height: 1080))
    private var pet = Pet(x: 750, size: 96, profile: .misty)
    private var random = SystemRandomNumberGenerator()

    private func run(seconds: Double, on walkways: [Walkway], others: [Pet] = [], mode: Pet.Mode = .free) {
        for _ in 0..<Int(seconds * 30) {
            pet.update(elapsed: 1.0 / 30, walkways: walkways, others: others, mode: mode, idleSeconds: 0, using: &random)
        }
    }

    private func drop(at point: CGPoint) {
        pet.carry(to: point, walkways: [laptop, monitor])
        pet.drop()
    }

    func testAScreenWithoutTheDockUsesItsWholeBottomEdge() {
        XCTAssertEqual(monitor.span, -1920...0)
        XCTAssertEqual(monitor.y, -98)
    }

    func testStaysWithTheDockUntilMoved() {
        for _ in 0..<600 {
            run(seconds: 1, on: [laptop, monitor])
            XCTAssertNil(pet.screen)
            XCTAssertTrue((448...1052).contains(pet.x))
        }
    }

    func testDroppedPetLivesOnTheOtherScreen() {
        drop(at: CGPoint(x: -900, y: 300))
        XCTAssertEqual(pet.x, -900)
        XCTAssertEqual(pet.height, 350)   // cursor above the monitor's lower edge, less half a pet
        var lowest = pet.x, highest = pet.x
        for _ in 0..<1200 {
            run(seconds: 1, on: [laptop, monitor])
            XCTAssertEqual(pet.screen, 2)
            lowest = min(lowest, pet.x)
            highest = max(highest, pet.x)
        }
        XCTAssertGreaterThanOrEqual(lowest, -1872)
        XCTAssertLessThanOrEqual(highest, -48)
        XCTAssertGreaterThan(highest - lowest, 700, "should use most of the edge")
    }

    func testCanBeCarriedBackToTheDock() {
        drop(at: CGPoint(x: -900, y: 300))
        drop(at: CGPoint(x: 600, y: 300))
        XCTAssertNil(pet.screen)
        run(seconds: 2, on: [laptop, monitor], mode: .focus)
        XCTAssertEqual(pet.x, 600)
        XCTAssertEqual(pet.pose, .sleep)
    }

    func testReturnsToTheDockWhenItsScreenIsDisconnected() {
        drop(at: CGPoint(x: -900, y: 300))
        run(seconds: 2, on: [laptop, monitor], mode: .focus)
        run(seconds: 1, on: [laptop], mode: .focus)
        XCTAssertNil(pet.screen)
        XCTAssertEqual(pet.x, 448)
    }

    func testFollowsTheDockToAnotherScreen() {
        let dockOnMonitor = Walkway(screen: 2, frame: monitor.frame, span: -1300 ... -600, y: -28)
        run(seconds: 1, on: [dockOnMonitor, Walkway(screen: 1, bottomOf: laptop.frame)], mode: .focus)
        XCTAssertNil(pet.screen)
        XCTAssertEqual(pet.x, -648)
    }

    func testPetsOnDifferentScreensDoNotPushEachOther() {
        // One screen above the other, so the pets share the same x.
        let above = Walkway(screen: 2, bottomOf: CGRect(x: 0, y: 982, width: 1512, height: 982))
        var other = Pet(x: 750, size: 96, profile: PetProfile.all[1])
        other.carry(to: CGPoint(x: 750, y: 1200), walkways: [laptop, above])
        other.drop()
        run(seconds: 2, on: [laptop, above], others: [other], mode: .focus)
        XCTAssertEqual(pet.x, 750)
    }

    func testNoScreensIsHarmless() {
        run(seconds: 1, on: [])
        pet.carry(to: .zero, walkways: [])
        XCTAssertEqual(pet.x, 750)
    }

    // MARK: Walking between screens

    /// Steps a roaming pet and returns its height above the bottom of the laptop screen.
    private func roam(on walkways: [Walkway], canRoam: Bool = true, mode: Pet.Mode = .onBreak) -> CGFloat {
        let elapsed = UpdateRate.interval(isHidden: false, isMoving: false, pets: [pet], hasHiddenDock: false, idleSeconds: 0)
        pet.update(elapsed: min(elapsed, UpdateRate.strolling), walkways: walkways, canRoam: canRoam, mode: mode, idleSeconds: 0, using: &random)
        return pet.ground(in: walkways)! + pet.height
    }

    func testVisitsBothScreensAndRestsOnlyWherePetsMay() {
        var visits: [UInt32?: Int] = [:]
        var previous = pet.screen
        for _ in 0..<(30 * 3600) {
            _ = roam(on: [laptop, monitor])
            if pet.screen != previous { visits[pet.screen, default: 0] += 1; previous = pet.screen }
            if pet.pose != .walk && pet.isOnGround {
                XCTAssertTrue((-1872 ... -48).contains(pet.x) || (448...1052).contains(pet.x), "rested at \(pet.x)")
            }
        }
        XCTAssertGreaterThan(visits[2, default: 0], 5)
        XCTAssertGreaterThan(visits[nil, default: 0], 5)
    }

    func testDropsAndJumpsSmoothlyInsteadOfTeleporting() {
        for profile in PetProfile.all {
            for multiplier in [0.6, 1, 1.6] as [CGFloat] {
                pet = Pet(x: 750, size: 96, profile: profile)
                pet.speedMultiplier = multiplier
                var y = roam(on: [laptop, monitor]), x = pet.x
                for _ in 0..<(30 * 300) {
                    let newY = roam(on: [laptop, monitor])
                    XCTAssertLessThan(abs(newY - y), 25, "\(profile.name) jumped from \(y) to \(newY) at \(pet.x)")
                    XCTAssertLessThan(abs(pet.x - x), 10)
                    // Never inside the laptop's ledge or the Dock.
                    if pet.x > -47 { XCTAssertGreaterThanOrEqual(newY, 0) }
                    if (353...1147).contains(pet.x) { XCTAssertGreaterThanOrEqual(newY, 70) }
                    (x, y) = (pet.x, newY)
                }
            }
        }
    }

    func testFocusDuringACrossingEndsInANapWherePetsMayRest() {
        for _ in 0..<100 {
            pet = Pet(x: 750, size: 96, profile: .misty)
            for _ in 0..<Int.random(in: 1...9000, using: &random) { _ = roam(on: [laptop, monitor]) }
            for _ in 0..<(30 * 40) { _ = roam(on: [laptop, monitor], mode: .focus) }
            XCTAssertEqual(pet.pose, .sleep)
            XCTAssertTrue(pet.isOnGround)
            XCTAssertTrue((-1872 ... -48).contains(pet.x) || (448...1052).contains(pet.x), "slept at \(pet.x)")
        }
    }

    func testStaysOnItsScreenWhenRoamingIsOffOrScreensDoNotTouch() {
        let apart = Walkway(screen: 2, bottomOf: monitor.frame.offsetBy(dx: -300, dy: 0))
        let above = Walkway(screen: 3, bottomOf: CGRect(x: 0, y: 982, width: 1512, height: 982))
        let corner = Walkway(screen: 4, bottomOf: CGRect(x: 1512, y: 982, width: 1512, height: 982))
        for _ in 0..<(30 * 1800) {
            _ = roam(on: [laptop, monitor], canRoam: false)
            XCTAssertNil(pet.screen)
        }
        for _ in 0..<(30 * 1800) {
            _ = roam(on: [laptop, apart, above, corner])
            XCTAssertNil(pet.screen)
        }
    }

    func testReturnsToTheDockIfAScreenDisconnectsDuringACrossing() {
        for _ in 0..<50 {
            pet = Pet(x: 750, size: 96, profile: PetProfile.all[2])
            while pet.screen == nil { _ = roam(on: [laptop, monitor]) }
            for _ in 0..<Int.random(in: 0...600, using: &random) { _ = roam(on: [laptop, monitor]) }
            for _ in 0..<(30 * 10) { _ = roam(on: [laptop], mode: .focus) }
            XCTAssertNil(pet.screen)
            XCTAssertEqual(pet.pose, .sleep)
            XCTAssertTrue((448...1052).contains(pet.x), "slept at \(pet.x)")
        }
    }
}
