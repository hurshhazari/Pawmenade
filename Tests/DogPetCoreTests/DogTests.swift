import DogPetCore
import XCTest

final class DogTests: XCTestCase {
    private let area = CGRect(x: 0, y: 50, width: 1000, height: 800)
    private var dog = Dog(x: 500, size: 96, walkSpeed: 90, napAfterSeconds: 120)

    private func run(seconds: Double, cursorX: CGFloat, idleSeconds: Double = 0) {
        for _ in 0..<Int(seconds * 30) {
            dog.update(elapsed: 1.0 / 30, area: area, cursorX: cursorX, idleSeconds: idleSeconds)
        }
    }

    func testSitsWhenCursorIsNear() {
        run(seconds: 1, cursorX: 600)
        XCTAssertEqual(dog.pose, .sit)
        XCTAssertEqual(dog.x, 500)
    }

    func testWalksTowardsDistantCursorAtWalkSpeed() {
        run(seconds: 1, cursorX: 100)
        XCTAssertEqual(dog.pose, .walk)
        XCTAssertTrue(dog.facingLeft)
        XCTAssertEqual(dog.x, 410, accuracy: 0.01)
    }

    func testStopsShortOfCursorAndInsideArea() {
        run(seconds: 20, cursorX: 5000)
        XCTAssertEqual(dog.pose, .sit)
        XCTAssertEqual(dog.x, 1000 - 48 - 30, accuracy: 3)
    }

    func testStaysPutWhenNotFollowing() {
        dog.followsCursor = false
        run(seconds: 1, cursorX: 0)
        XCTAssertEqual(dog.pose, .sit)
        XCTAssertEqual(dog.x, 500)
    }

    func testNapsWhenIdleAndWakesOnInput() {
        run(seconds: 1, cursorX: 0, idleSeconds: 121)
        XCTAssertEqual(dog.pose, .sleep)
        XCTAssertEqual(dog.x, 500)
        run(seconds: 1, cursorX: 500)
        XCTAssertEqual(dog.pose, .sit)
    }

    func testHopLeavesTheGroundAndLands() {
        dog.hop()
        run(seconds: 0.2, cursorX: 500)
        XCTAssertGreaterThan(dog.height, 0)
        run(seconds: 1, cursorX: 500)
        XCTAssertTrue(dog.isOnGround)
    }

    func testCarriedDogStaysInsideAreaAndFallsWhenDropped() {
        dog.carry(to: CGPoint(x: -300, y: 400), in: area)
        run(seconds: 1, cursorX: 900)
        XCTAssertEqual(dog.x, 48)
        XCTAssertEqual(dog.height, 302)
        XCTAssertFalse(dog.isOnGround)

        dog.drop()
        run(seconds: 2, cursorX: 48)
        XCTAssertTrue(dog.isOnGround)
    }
}
