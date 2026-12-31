import CoreGraphics

/// Where pets can stand on one screen: on the Dock, or along the bottom edge of a screen without it.
public struct Walkway: Equatable {
    /// The display's number, which stays the same when other screens come and go.
    public let screen: UInt32
    public let frame: CGRect
    /// The left and right ends of the ground.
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
}
