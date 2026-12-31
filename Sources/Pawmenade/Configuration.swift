import CoreGraphics

/// Things to tweak that aren't in the Settings window. Each pet's own habits are in `PetProfile`.
enum Configuration {
    /// Nudge up (+) or down (-) if paws float above or sink into the Dock.
    static let dockOffset: CGFloat = -2
    /// Speed of the legs, in frames per second.
    static let walkFrameRate = 8.0
    static let happyFrameRate = 6.0
    static let restingFrameRate = 1.5
    /// How often the app updates while the pet moves, rests and is hidden.
    static let movingInterval = 1.0 / 30
    static let restingInterval = 0.2
    static let hiddenInterval = 5.0
    /// A sound that comes with macOS, played when a focus session or break ends.
    static let timerSound = "Glass"
}
