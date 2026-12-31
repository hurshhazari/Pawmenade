/// How often the app updates, in seconds between updates.
public enum UpdateRate {
    public static let moving = 1.0 / 30
    /// The legs of a walking pet change only 8 times per second.
    public static let strolling = 1.0 / 20
    /// Often enough to see the cursor open a hidden Dock.
    public static let watchingDock = 0.2
    /// One update for each picture of a pet that naps or sits.
    public static let resting = 2.0 / 3
    public static let hidden = 5.0
    /// The cursor can open a hidden Dock only while it moves.
    private static let recentInput = 2.0

    /// `isMoving` is whether anything other than the pets moves.
    public static func interval(isHidden: Bool, isMoving: Bool, pets: [Pet], hasHiddenDock: Bool, idleSeconds: Double) -> Double {
        if isHidden { return hidden }
        let movingPets = pets.filter(\.isMoving)
        if isMoving || !movingPets.allSatisfy(\.isStrolling) { return moving }
        if !movingPets.isEmpty { return strolling }
        return hasHiddenDock && idleSeconds < recentInput ? watchingDock : resting
    }
}
