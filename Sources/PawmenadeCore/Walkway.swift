import CoreGraphics

extension ClosedRange where Bound == CGFloat {
    /// The nearest value to `value` that keeps something `width` wide inside the range.
    func clamp(_ value: CGFloat, width: CGFloat) -> CGFloat {
        guard upperBound - lowerBound > width else { return (lowerBound + upperBound) / 2 }
        return Swift.min(Swift.max(value, lowerBound + width / 2), upperBound - width / 2)
    }
}

/// Where pets can stand on one screen: on the Dock, or along the bottom edge of a screen without it.
public struct Walkway: Equatable {
    /// The display's number, which stays the same when other screens come and go.
    public let screen: UInt32
    public let frame: CGRect
    /// The left and right ends of the ground pets rest on.
    public let span: ClosedRange<CGFloat>
    /// The height of the ground.
    public let y: CGFloat

    public init(screen: UInt32, frame: CGRect, span: ClosedRange<CGFloat>, y: CGFloat) {
        self.screen = screen
        self.frame = frame
        self.span = span
        self.y = y
    }

    /// The bottom edge of a screen that doesn't have the Dock.
    public init(screen: UInt32, bottomOf frame: CGRect) {
        self.init(screen: screen, frame: frame, span: frame.minX...frame.maxX, y: frame.minY)
    }

    /// Whether the screens meet side by side, so that a pet can walk from one to the other.
    public func touches(_ other: Walkway) -> Bool {
        let sidesMeet = abs(frame.minX - other.frame.maxX) < 1 || abs(frame.maxX - other.frame.minX) < 1
        return sidesMeet && max(frame.minY, other.frame.minY) < min(frame.maxY, other.frame.maxY)
    }

    /// The highest ground under a pet that stretches over `body`, or nil if it is off this screen.
    /// Beside the Dock, that is the bottom edge of the screen.
    func ground(under body: ClosedRange<CGFloat>) -> CGFloat? {
        func isOver(_ range: ClosedRange<CGFloat>) -> Bool {
            body.upperBound > range.lowerBound + 0.01 && body.lowerBound < range.upperBound - 0.01
        }
        guard isOver(frame.minX...frame.maxX) else { return nil }
        return isOver(span) ? max(y, frame.minY) : frame.minY
    }
}
