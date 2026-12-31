import CoreGraphics

/// Where the pet is and what it is doing. Knows nothing about windows or drawing.
public struct Pet {
    /// Whether the user is focusing (the pet sleeps), on a break (it walks a lot) or neither.
    public enum Mode { case free, focus, onBreak }

    private static let gravity: CGFloat = 900
    private static let hopSpeed: CGFloat = 260
    private static let breakRest = 1.0...3.0

    public var size: CGFloat
    public var profile: PetProfile
    /// The user's speed setting, applied on top of the pet's own speed.
    public var speedMultiplier: CGFloat = 1

    /// Horizontal centre of the pet, in screen coordinates.
    public private(set) var x: CGFloat
    /// Distance above the ground.
    public private(set) var height: CGFloat = 0
    public private(set) var pose = Pose.sit
    public private(set) var facingLeft = false
    public private(set) var isHeld = false
    private var fallSpeed: CGFloat = 0
    private var destination: CGFloat?
    private var restSeconds: ClosedRange<Double>
    private var restRemaining: Double

    public var isOnGround: Bool { !isHeld && height == 0 }
    public var isMoving: Bool { !isOnGround || fallSpeed > 0 || pose == .walk }

    public init(x: CGFloat, size: CGFloat, profile: PetProfile) {
        self.x = x
        self.size = size
        self.profile = profile
        restSeconds = profile.restSeconds
        restRemaining = profile.restSeconds.lowerBound
    }

    /// Moves the pet forward in time by `elapsed` seconds. `span` is the ground it may use.
    public mutating func update<Random: RandomNumberGenerator>(
        elapsed: Double, span: ClosedRange<CGFloat>, mode: Mode, idleSeconds: Double, using random: inout Random
    ) {
        fall(elapsed: elapsed)
        guard isOnGround else { return }

        if mode == .focus { destination = nil }   // cut a stroll short
        restSeconds = mode == .onBreak ? Self.breakRest : profile.restSeconds
        restRemaining = min(restRemaining, restSeconds.upperBound)
        returnToSpan(span)
        if let destination {
            walk(to: destination, elapsed: elapsed, using: &random)
        } else if mode == .focus || (mode == .free && idleSeconds > profile.napAfterSeconds) {
            pose = .sleep
        } else {
            pose = .sit
            restRemaining -= elapsed
            if restRemaining <= 0 { chooseDestination(in: span, using: &random) }
        }
    }

    public mutating func hop() {
        if height == 0 { fallSpeed = Self.hopSpeed }
    }

    public mutating func carry(to point: CGPoint, ground: CGFloat, span: ClosedRange<CGFloat>) {
        isHeld = true
        fallSpeed = 0
        destination = nil
        pose = .sit
        x = clamp(point.x, to: span)
        height = max(0, point.y - ground - size / 2)
    }

    public mutating func drop() {
        isHeld = false
    }

    private mutating func fall(elapsed: Double) {
        guard !isHeld && (height > 0 || fallSpeed > 0) else { return }
        fallSpeed -= Self.gravity * CGFloat(elapsed)
        height = max(0, height + fallSpeed * CGFloat(elapsed))
        if height == 0 { fallSpeed = 0 }
    }

    private mutating func walk<Random: RandomNumberGenerator>(
        to destination: CGFloat, elapsed: Double, using random: inout Random
    ) {
        let gap = destination - x
        let step = profile.walkSpeed * speedMultiplier * CGFloat(elapsed)
        pose = .walk
        facingLeft = gap < 0
        if abs(gap) > step {
            x += gap < 0 ? -step : step
        } else {
            x = destination
            self.destination = nil
            pose = .sit
            restRemaining = .random(in: restSeconds, using: &random)
        }
    }

    private mutating func chooseDestination<Random: RandomNumberGenerator>(
        in span: ClosedRange<CGFloat>, using random: inout Random
    ) {
        let choice = clamp(.random(in: span, using: &random), to: span)
        if abs(choice - x) >= size / 2 {
            destination = choice
        } else {
            restRemaining = .random(in: restSeconds, using: &random)   // too close to bother
        }
    }

    /// Handles a Dock that got shorter or moved to another screen.
    private mutating func returnToSpan(_ span: ClosedRange<CGFloat>) {
        if let destination { self.destination = clamp(destination, to: span) }
        let nearest = clamp(x, to: span)
        if abs(nearest - x) > size * 2 {
            x = nearest
            destination = nil
        } else if nearest != x {
            destination = nearest
        }
    }

    /// Keeps the whole pet, not just its centre, inside `span`.
    private func clamp(_ value: CGFloat, to span: ClosedRange<CGFloat>) -> CGFloat {
        guard span.upperBound - span.lowerBound > size else { return (span.lowerBound + span.upperBound) / 2 }
        return min(max(value, span.lowerBound + size / 2), span.upperBound - size / 2)
    }
}
