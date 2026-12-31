import PawmenadeCore
import XCTest

/// Strokes and throws, which both depend on how the cursor moves.
final class CursorTests: XCTestCase {
    /// Moves through `points`, 5 points at a time, and counts the strokes.
    private func strokes(through points: [CGFloat], secondsPerPoint: Double = 0.002) -> Int {
        var detector = StrokeDetector(), count = 0, x = points[0], time = 0.0
        for target in points {
            while x != target {
                x += max(-5, min(5, target - x))
                time += 5 * secondsPerPoint
                if detector.move(to: x, at: time) { count += 1 }
            }
        }
        return count
    }

    func testPassingByIsNotAStroke() {
        XCTAssertEqual(strokes(through: [0, 500]), 0)
        XCTAssertEqual(strokes(through: [500, 0]), 0)
        XCTAssertEqual(strokes(through: [0, 90, 0]), 0, "there and back once")
    }

    func testBackAndForthIsAStroke() {
        XCTAssertEqual(strokes(through: [0, 60, 0, 60]), 1)
        XCTAssertEqual(strokes(through: [0, 60, 0, 60, 0, 60]), 2)
    }

    func testSlowOrTinyMovementsAreNotStrokes() {
        XCTAssertEqual(strokes(through: [0, 60, 0, 60], secondsPerPoint: 0.05), 0)
        XCTAssertEqual(strokes(through: [0, 5, 0, 5, 0, 5, 0]), 0)
    }

    func testDragSpeedUsesOnlyTheLastMoments() {
        var drag = DragSpeed()
        for step in 0...20 { drag.add(CGPoint(x: Double(step) * 5, y: Double(step) * 10), at: Double(step) / 100) }
        XCTAssertEqual(drag.speed(at: 0.2).dx, 500, accuracy: 1)
        XCTAssertEqual(drag.speed(at: 0.2).dy, 1_000, accuracy: 1)
        XCTAssertEqual(drag.speed(at: 0.5), .zero, "held still before letting go")
        XCTAssertEqual(DragSpeed().speed(at: 1), .zero)
    }
}
