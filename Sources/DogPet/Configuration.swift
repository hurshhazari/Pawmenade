import CoreGraphics

/// Things to tweak that aren't in the Settings window.
enum Configuration {
    static let dogName = "Misty"
    /// Points per second at normal speed.
    static let walkSpeed: CGFloat = 90
    /// Nudge up (+) or down (-) if paws float above or sink into the Dock.
    static let dockOffset: CGFloat = -2
    /// The dog sleeps when you haven't touched the Mac for this long.
    static let napAfterSeconds = 120.0
    /// Speed of the legs, in frames per second.
    static let walkFrameRate = 8.0
    static let restingFrameRate = 1.5
    /// How often the app updates while the dog moves, rests and is hidden.
    static let movingInterval = 1.0 / 30
    static let restingInterval = 0.2
    static let hiddenInterval = 5.0
    /// A sound that comes with macOS, played when a focus session or break ends.
    static let timerSound = "Glass"
}
