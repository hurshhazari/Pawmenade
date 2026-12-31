import CoreGraphics

/// Things to tweak.
enum Configuration {
    static let dogName = "Misty"
    /// On-screen size in points. Sprites are 48 px, so use 48, 96 or 144 for crisp pixels.
    static let dogSize: CGFloat = 96
    /// Points per second.
    static let walkSpeed: CGFloat = 90
    /// Nudge up (+) or down (-) if paws float above or sink into the Dock.
    static let dockOffset: CGFloat = -2
    /// The dog sleeps when you haven't touched the Mac for this long.
    static let napAfterSeconds = 120.0
    /// Speed of the legs, in frames per second.
    static let walkFrameRate = 8.0
    static let restingFrameRate = 1.5
}
