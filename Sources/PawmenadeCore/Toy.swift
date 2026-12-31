import CoreGraphics

/// Something the pets play with.
public struct Toy {
    /// Each raw value is also the name of a sprite sheet in Resources/sprites/toys.
    public enum Kind: String, CaseIterable { case treat, ball, mug }

    private static let rollingSlowdown: CGFloat = 250

    public let kind: Kind
    public let size: CGFloat
    /// Horizontal centre, in screen coordinates.
    public internal(set) var x: CGFloat
    /// The height of the ground below the toy.
    public internal(set) var ground: CGFloat
    public internal(set) var isBroken = false
    var isHeld = false
    var flight: Flight

    /// The height of the toy's lower edge, in screen coordinates.
    public var y: CGFloat { ground + flight.height }
    public var isMoving: Bool { flight.isActive || flight.drift != 0 }

    init(_ kind: Kind, size: CGFloat, x: CGFloat, height: CGFloat = 0, on walkway: Walkway) {
        self.kind = kind
        self.size = size
        self.x = x
        ground = walkway.y
        flight = Flight(height: height)
    }

    /// Flies, bounces and rolls until it stops. Returns whether it has just landed.
    mutating func update(elapsed: Double, over walkway: Walkway, bounces: Bool = true) -> Bool {
        guard !isHeld else { return false }
        let wasFlying = flight.isActive
        let hasLanded = flight.fall(elapsed: elapsed, bounces: bounces)
        flight.move(&x, elapsed: elapsed, over: walkway, size: size)
        if wasFlying { return hasLanded }
        let slowdown = Self.rollingSlowdown * CGFloat(elapsed)
        flight.drift = flight.drift > 0 ? max(0, flight.drift - slowdown) : min(0, flight.drift + slowdown)
        return false
    }
}
