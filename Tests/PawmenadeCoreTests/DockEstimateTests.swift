import PawmenadeCore
import XCTest

final class DockEstimateTests: XCTestCase {
    private let screen = CGRect(x: -1920, y: -98, width: 1920, height: 1080)

    func testMatchesMeasuredDocks() {
        for (icons, width) in [(15, 891.0), (16, 946.0), (17, 1001.0)] {
            XCTAssertEqual(DockEstimate(iconSize: 51, iconCount: icons).width, width, accuracy: 3)
        }
    }

    func testSpanIsCentredOnItsScreen() {
        let span = DockEstimate(iconSize: 50, iconCount: 10).span(on: screen)
        XCTAssertEqual((span.lowerBound + span.upperBound) / 2, -960)
    }

    func testSpanNeverLeavesTheScreen() {
        let span = DockEstimate(iconSize: 128, iconCount: 200).span(on: screen)
        XCTAssertEqual(span, -1920...0)
    }

    func testLargeNegativeAdjustmentIsSafe() {
        let estimate = DockEstimate(iconSize: 48, iconCount: 0, widthAdjustment: -5000)
        XCTAssertEqual(estimate.span(on: screen), -960...(-960))
    }
}
