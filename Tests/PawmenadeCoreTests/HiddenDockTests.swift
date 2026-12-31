import PawmenadeCore
import XCTest

final class HiddenDockTests: XCTestCase {
    private let screen = CGRect(x: 0, y: 0, width: 1000, height: 800)
    private var dock = HiddenDock()

    private func moveCursor(_ x: CGFloat, _ y: CGFloat) {
        for _ in 0..<30 {
            dock.update(elapsed: 1.0 / 30, cursor: CGPoint(x: x, y: y), screen: screen, dockHeight: 70)
        }
    }

    func testOpensAtTheEdgeAndStaysOpenWhileTheCursorIsOnTheDock() {
        moveCursor(500, 40)
        XCTAssertEqual(dock.lift, 0)
        moveCursor(500, 0)
        XCTAssertEqual(dock.lift, 70)
        moveCursor(500, 40)
        XCTAssertEqual(dock.lift, 70)
        moveCursor(500, 300)
        XCTAssertEqual(dock.lift, 0)
        XCTAssertFalse(dock.isSliding)
    }

    func testIgnoresACursorOnAnotherScreen() {
        moveCursor(-200, 0)
        XCTAssertEqual(dock.lift, 0)
        moveCursor(500, -50)
        XCTAssertEqual(dock.lift, 0)
    }
}
