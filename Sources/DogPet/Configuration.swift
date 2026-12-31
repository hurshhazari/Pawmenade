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
    /// Points to add (+) or remove (-) if the dog stops short of the Dock's ends or walks past them.
    static let dockWidthAdjustment: CGFloat = 0
    /// The dog sleeps when you haven't touched the Mac for this long.
    static let napAfterSeconds = 120.0
    static let focusMinutes = 25.0
    static let breakMinutes = 5.0
    /// Speed of the legs, in frames per second.
    static let walkFrameRate = 8.0
    static let restingFrameRate = 1.5
    /// How often the app updates while the dog moves, and while it rests.
    static let movingInterval = 1.0 / 30
    static let restingInterval = 0.2
}
