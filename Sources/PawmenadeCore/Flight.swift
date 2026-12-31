import CoreGraphics

/// The height and speed of a pet or a toy that is off the ground.
struct Flight: Equatable {
    static let gravity: CGFloat = 900
    /// Slower than this, letting go is a drop and not a throw.
    private static let slowestThrow: CGFloat = 250
    private static let fastestThrow: CGFloat = 1_200
    private static let slowestBounce: CGFloat = 300

    /// Distance above the ground.
    var height: CGFloat = 0
    /// Upward speed, in points per second.
    var rise: CGFloat = 0
    /// Sideways speed.
    var drift: CGFloat = 0

    var isActive: Bool { height > 0 || rise > 0 }

    /// Starts a throw, or a plain drop if `speed` is low. Returns whether it is a throw.
    mutating func launch(at speed: CGVector) -> Bool {
        (rise, drift) = (0, 0)
        guard hypot(speed.dx, speed.dy) >= Self.slowestThrow else { return false }
        func limit(_ value: CGFloat) -> CGFloat { min(max(value, -Self.fastestThrow), Self.fastestThrow) }
        drift = limit(speed.dx)
        rise = limit(speed.dy)
        if height == 0 { rise = max(rise, 150) }   // skips along instead of sticking to the ground
        return true
    }

    /// Moves up or down. Returns whether this ended on the ground, after any bounces.
    mutating func fall(elapsed: Double, bounces: Bool) -> Bool {
        guard isActive else { return false }
        rise -= Self.gravity * CGFloat(elapsed)
        height = max(0, height + rise * CGFloat(elapsed))
        guard height == 0 else { return false }
        if bounces && -rise > Self.slowestBounce {
            rise *= -0.4
            drift *= 0.6
            return false
        }
        rise = 0
        return true
    }

    /// Moves `x` sideways, turning back at the ends of the ground, and keeps below the top of the screen.
    /// Call it after `fall`.
    mutating func move(_ x: inout CGFloat, elapsed: Double, over walkway: Walkway, size: CGFloat) {
        let next = x + drift * CGFloat(elapsed)
        x = walkway.span.clamp(next, width: size)
        if x != next { drift *= -0.5 }
        let ceiling = walkway.frame.maxY - walkway.y - size
        if height > ceiling { (height, rise) = (max(0, ceiling), min(rise, 0)) }
    }
}
