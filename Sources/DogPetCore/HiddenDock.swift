import CoreGraphics

/// Guesses when a hidden Dock is open: it slides up when the cursor touches the
/// bottom edge of the screen, and leaves when the cursor moves off it.
public struct HiddenDock {
    private static let edge: CGFloat = 2
    private static let slideSpeed: CGFloat = 400

    private var isOpen = false
    /// How far the Dock has slid up.
    public private(set) var lift: CGFloat = 0
    public private(set) var isSliding = false

    public init() {}

    public mutating func update(elapsed: Double, cursor: CGPoint, screen: CGRect, dockHeight: CGFloat) {
        let isOnScreen = cursor.x >= screen.minX && cursor.x <= screen.maxX && cursor.y >= screen.minY
        isOpen = isOnScreen && cursor.y - screen.minY <= (isOpen ? dockHeight : Self.edge)

        let target = isOpen ? dockHeight : 0
        let step = Self.slideSpeed * CGFloat(elapsed)
        lift = lift < target ? min(target, lift + step) : max(target, lift - step)
        isSliding = lift != target
    }
}
