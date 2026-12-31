import CoreGraphics

/// Things to tweak that aren't in the Settings window. Each pet's own habits are in `PetProfile`.
enum Configuration {
    /// Nudge up (+) or down (-) if paws float above or sink into the Dock.
    static let dockOffset: CGFloat = -2
    /// Speed of the legs, in frames per second.
    static let walkFrameRate = 8.0
    static let happyFrameRate = 6.0
    static let restingFrameRate = 1.5
    /// A sound that comes with macOS, played when a focus session or break ends.
    static let timerSound = "Glass"
    /// The same, played when a pet shows a reminder.
    static let reminderSound = "Pop"
    /// How long a reminder stays, unless the user clicks the pet.
    static let reminderSeconds = 15.0
}
