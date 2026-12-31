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
    /// The screen the user dropped the pet on, or nil while it stays with the Dock.
    public private(set) var screen: UInt32?
    private var fallSpeed: CGFloat = 0
    private var destination: CGFloat?
    private var restSeconds: ClosedRange<Double>
    private var restRemaining: Double

    /// Where the pet is resting or about to rest.
    public var restPoint: CGFloat { destination ?? x }
    public var isOnGround: Bool { !isHeld && height == 0 }
    public var isMoving: Bool { !isOnGround || fallSpeed > 0 || pose == .walk }

    public init(x: CGFloat, size: CGFloat, profile: PetProfile) {
        self.x = x
        self.size = size
        self.profile = profile
        restSeconds = profile.restSeconds
        restRemaining = profile.restSeconds.lowerBound
    }

    /// Moves the pet forward in time by `elapsed` seconds. `walkways` has one for each
    /// screen, the Dock's first. The pet keeps clear of `others` on its screen when it stops.
    public mutating func update<Random: RandomNumberGenerator>(
        elapsed: Double, walkways: [Walkway], others: [Pet] = [], mode: Mode, idleSeconds: Double, using random: inout Random
    ) {
        fall(elapsed: elapsed)
        guard isOnGround, let walkway = walkway(in: walkways) else { return }
        settle(on: walkway, in: walkways)   // back to the Dock if the pet's screen was disconnected
        let span = walkway.span
        let others = others.filter { !$0.isHeld && $0.screen == screen }.map(\.restPoint)

        restSeconds = mode == .onBreak ? Self.breakRest : profile.restSeconds
        restRemaining = min(restRemaining, restSeconds.upperBound)
        returnToSpan(span)
        let clearSpot = clearSpot(near: x, in: span, others: others)
        if destination == nil {
            if clearSpot != x { destination = clearSpot }   // move over
        } else if mode == .focus && clearSpot == x {
            destination = nil   // cut a stroll short
        }
        if let destination {
            walk(to: destination, elapsed: elapsed, using: &random)
        } else if mode == .focus || (mode == .free && idleSeconds > profile.napAfterSeconds) {
            pose = .sleep
        } else {
            pose = .sit
            restRemaining -= elapsed
            if restRemaining <= 0 { chooseDestination(in: span, others: others, using: &random) }
        }
    }

    public mutating func hop() {
        if height == 0 { fallSpeed = Self.hopSpeed }
    }

    /// The ground the pet is on: its own screen's, or the Dock's.
    public func walkway(in walkways: [Walkway]) -> Walkway? {
        walkways.first { $0.screen == screen } ?? walkways.first
    }

    /// Moves the pet with the cursor, onto whichever screen the cursor is on.
    public mutating func carry(to point: CGPoint, walkways: [Walkway]) {
        guard let walkway = walkways.first(where: { $0.frame.contains(point) }) ?? walkway(in: walkways) else { return }
        settle(on: walkway, in: walkways)
        isHeld = true
        fallSpeed = 0
        destination = nil
        pose = .sit
        x = clamp(point.x, to: walkway.span)
        height = max(0, point.y - walkway.y - size / 2)
    }

    public mutating func drop() {
        isHeld = false
    }

    private mutating func settle(on walkway: Walkway, in walkways: [Walkway]) {
        screen = walkway == walkways.first ? nil : walkway.screen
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
        in span: ClosedRange<CGFloat>, others: [CGFloat], using random: inout Random
    ) {
        let choice = clearSpot(near: clamp(.random(in: span, using: &random), to: span), in: span, others: others)
        if abs(choice - x) >= size / 2 {
            destination = choice
        } else {
            restRemaining = .random(in: restSeconds, using: &random)   // too close to bother
        }
    }

    /// The closest place to `point` that doesn't overlap another pet, or `point` itself if it is already clear.
    /// On a Dock too short for that, pets may overlap a little.
    private func clearSpot(near point: CGFloat, in span: ClosedRange<CGFloat>, others: [CGFloat]) -> CGFloat {
        guard !others.isEmpty else { return point }
        // Each pet blocks at most twice the gap, so there is always room for the smaller one.
        let room = max(0, span.upperBound - span.lowerBound - size)
        for gap in [size, min(size, room / CGFloat(2 * others.count))] {
            let spots = [point] + others.flatMap { [$0 - gap, $0 + gap] }
            let clear = spots.filter { spot in
                abs(clamp(spot, to: span) - spot) < 0.01 && others.allSatisfy { abs($0 - spot) > gap - 0.01 }
            }
            if let nearest = clear.min(by: { abs($0 - point) < abs($1 - point) }) { return nearest }
        }
        return point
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
