/// What the pet is doing. Each raw value is also the name of a sprite sheet.
public enum Pose: String, CaseIterable {
    case walk, sit, happy, sleep

    /// How many frames the pose has in an accessory's strip, which holds every pose in the order above.
    public var frameCount: Int { self == .sleep ? 2 : 4 }
}
