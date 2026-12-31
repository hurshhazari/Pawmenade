import CoreGraphics

/// Where the pet is and what it is doing. Knows nothing about windows or drawing.
public struct Pet {
    /// Whether the user is focusing (the pet sleeps), on a break (it walks a lot) or neither.
    public enum Mode { case free, focus, onBreak }

    private static let hopSpeed: CGFloat = 260
    private static let breakRest = 1.0...3.0
    /// How often a stroll leads to the next screen.
    private static let crossingChance = 0.25
    /// How far above a ledge the pet jumps.
    private static let jumpClearance: CGFloat = 12
    private static let runningPace: CGFloat = 3.5
    private static let happySeconds = 2.0
    private static let shakeSeconds = 0.5
    /// How long a pet remembers that it was stroked.
    private static let strokeMemory = 60.0

    public var size: CGFloat
    public var profile: PetProfile
    /// The user's speed setting, applied on top of the pet's own speed.
    public var speedMultiplier: CGFloat = 1
    /// The user's rest and nap settings. Breaks and focus sessions ignore them.
    public var restMultiplier = 1.0
    public var napMultiplier = 1.0

    /// Horizontal centre of the pet, in screen coordinates.
    public private(set) var x: CGFloat
    private var flight = Flight()
    /// Distance above the ground.
    public var height: CGFloat { flight.height }
    public private(set) var pose = Pose.sit
    public private(set) var facingLeft = false
    public private(set) var isHeld = false
    /// The screen the pet lives on, or nil while it is on the Dock's.
    public private(set) var screen: UInt32?
    /// The screen the pet is leaving, while it walks to `screen`.
    private var leaving: UInt32?
    private var destination: CGFloat? {
        didSet { if destination == nil { (pace, isSettling) = (1, false) } }
    }
    /// How fast the pet goes to its destination, where 1 is a walk.
    public private(set) var pace: CGFloat = 1
    /// Whether the pet may finish its walk after a focus session starts.
    private var isSettling = false
    private var isThrown = false
    private var shakeRemaining = 0.0
    private var happyRemaining = 0.0
    private var stayRemaining = 0.0
    private var dashesLeft = 0
    private var strokes = 0
    private var strokesForgottenIn = 0.0
    private var isWalkingOff = false
    private var restSeconds: ClosedRange<Double>
    private var restRemaining: Double

    /// Where the pet is resting or about to rest.
    public var restPoint: CGFloat { destination ?? x }
    public var isOnGround: Bool { !isHeld && height == 0 }
    public var isMoving: Bool {
        !isOnGround || flight.isActive || isWalking || pose == .walk || pose == .happy || shakeRemaining > 0 || dashesLeft > 0
    }
    public var isRunning: Bool { pace > 1 }
    /// Whether the pet's only movement is a walk, which looks smooth with fewer updates.
    public var isStrolling: Bool {
        isOnGround && !flight.isActive && pose == .walk && !isRunning && shakeRemaining <= 0 && dashesLeft == 0
    }
    /// Whether the pet can take part in something: not held, in the air or between screens.
    var isFree: Bool { isOnGround && !flight.isActive && leaving == nil }
    var isWalking: Bool { destination != nil }
    var isHappy: Bool { happyRemaining > 0 }

    public init(x: CGFloat, size: CGFloat, profile: PetProfile) {
        self.x = x
        self.size = size
        self.profile = profile
        restSeconds = profile.restSeconds
        restRemaining = profile.restSeconds.lowerBound
    }

    /// Moves the pet forward in time by `elapsed` seconds. `walkways` has one for each
    /// screen, the Dock's first. The pet keeps clear of `others` on its screen when it stops, and
    /// sometimes walks to a screen beside it if `canRoam`, or dashes about if `isPlayful`.
    public mutating func update<Random: RandomNumberGenerator>(
        elapsed: Double, walkways: [Walkway], others: [Pet] = [], canRoam: Bool = false, isPlayful: Bool = false,
        mode: Mode, idleSeconds: Double, using random: inout Random
    ) {
        fall(elapsed: elapsed, over: walkway(in: walkways))
        strokesForgottenIn -= elapsed
        if strokesForgottenIn <= 0 { strokes = 0 }
        let usualRest = profile.restSeconds.lowerBound * restMultiplier...profile.restSeconds.upperBound * restMultiplier
        restSeconds = mode == .onBreak ? Self.breakRest : usualRest
        if leaving != nil {
            cross(elapsed: elapsed, walkways: walkways, mode: mode, using: &random)
            return
        }
        guard isOnGround, !flight.isActive, let walkway = walkway(in: walkways) else { return }
        settle(on: walkway, in: walkways)   // back to the Dock if the pet's screen was disconnected
        let span = walkway.span
        if mode == .focus { (dashesLeft, isWalkingOff, stayRemaining) = (0, false, 0) }
        if reactInPlace(elapsed: elapsed) { return }

        let neighbours = canRoam ? walkways.filter(walkway.touches) : []
        func pets(on walkway: Walkway) -> [Pet] {
            others.filter { !$0.isHeld && $0.walkway(in: walkways) == walkway }
        }
        let others = pets(on: walkway)

        restRemaining = min(restRemaining, restSeconds.upperBound)
        let clearSpot = clearSpot(near: x, in: span, others: others)
        if destination == nil && (dashesLeft > 0 || isWalkingOff) {
            let hasRoomToDash = span.upperBound - span.lowerBound >= size * 3
            if isWalkingOff || hasRoomToDash { destination = farEnd(of: span) }
            if !isWalkingOff && hasRoomToDash { pace = Self.runningPace }
            dashesLeft = hasRoomToDash ? max(0, dashesLeft - 1) : 0
            isWalkingOff = false
        }
        if destination == nil {
            if clearSpot != x { destination = clearSpot }   // move over
        } else if mode == .focus && clearSpot == x && !isSettling {
            destination = nil   // cut a stroll short
        }
        returnToSpan(span)
        if let destination {
            walk(to: destination, elapsed: elapsed, using: &random)
        } else if mode == .focus || (mode == .free && idleSeconds > profile.napAfterSeconds * napMultiplier) {
            pose = .sleep
        } else {
            pose = .sit
            restRemaining -= elapsed
            guard restRemaining <= 0 else { return }
            if isPlayful, Double.random(in: 0..<1, using: &random) < profile.zoomiesChance {
                startZoomies()
                return
            }
            if !neighbours.isEmpty, Double.random(in: 0..<1, using: &random) < Self.crossingChance {
                let next = neighbours.randomElement(using: &random)!
                leaving = walkway.screen
                settle(on: next, in: walkways)
                destination = spot(in: next.span, others: pets(on: next), using: &random)
            } else {
                chooseDestination(in: span, others: others, using: &random)
            }
        }
    }

    public mutating func hop() {
        if height == 0 { flight.rise = Self.hopSpeed }
    }

    /// Runs from end to end a few times, starting with the next update.
    public mutating func startZoomies() {
        dashesLeft = 3
    }

    /// Answers a stroke with what the pet says, or nil if it is too busy to notice.
    public mutating func stroke() -> String? {
        guard isFree else { return nil }
        if pose == .sleep { return "♥" }
        strokes += 1
        strokesForgottenIn = Self.strokeMemory
        if let limit = profile.strokeLimit, strokes > limit {
            walkOff()
            return "..."
        }
        enjoy()
        return profile.species == .cat ? "Purr..." : "♥"
    }

    // MARK: Told what to do by a game

    /// Stops and wags for a moment.
    mutating func enjoy() {
        guard isFree else { return }
        stop()
        happyRemaining = Self.happySeconds
    }

    /// Goes to the other end of the ground, having had enough.
    mutating func walkOff() {
        guard isFree else { return }
        stop()
        isWalkingOff = true
    }

    /// Goes to `x`, or as near as it can. With `isSettling`, it carries on when focus starts.
    mutating func go(to x: CGFloat, pace: CGFloat = 1, isSettling: Bool = false) {
        guard isFree else { return }
        stop()
        destination = x
        self.pace = pace
        self.isSettling = isSettling
    }

    mutating func run(to x: CGFloat) { go(to: x, pace: Self.runningPace) }

    /// Sits still for `seconds`, even on top of another pet.
    mutating func stay(for seconds: Double) {
        guard isFree else { return }
        stop()
        stayRemaining = seconds
    }

    /// Sits and looks towards `x`, but naps, or makes room for others, as usual.
    mutating func watch(_ x: CGFloat) {
        guard isFree, !isWalking, happyRemaining <= 0 else { return }
        dashesLeft = 0
        restRemaining = max(restRemaining, 1)
        face(x)
    }

    mutating func face(_ x: CGFloat) {
        if x != self.x { facingLeft = x < self.x }
    }

    /// Forgets whatever it was doing.
    private mutating func stop() {
        destination = nil
        dashesLeft = 0
        isWalkingOff = false
        (happyRemaining, stayRemaining, shakeRemaining) = (0, 0, 0)
    }

    /// Shaking, wagging or staying put, which come before walking. Returns whether the pet is doing so.
    private mutating func reactInPlace(elapsed: Double) -> Bool {
        if shakeRemaining > 0 {
            shakeRemaining -= elapsed
            facingLeft = Int(shakeRemaining * 10) % 2 == 0   // too fast to be a turn, so it looks like a shake
            pose = .sit
        } else if happyRemaining > 0 {
            happyRemaining -= elapsed
            pose = .happy
        } else if stayRemaining > 0 {
            stayRemaining -= elapsed
            pose = .sit
        } else {
            return false
        }
        return true
    }

    func farEnd(of span: ClosedRange<CGFloat>) -> CGFloat {
        clamp(x > (span.lowerBound + span.upperBound) / 2 ? span.lowerBound : span.upperBound, to: span)
    }

    /// The ground the pet is on: its own screen's, or the Dock's.
    public func walkway(in walkways: [Walkway]) -> Walkway? {
        walkways.first { $0.screen == screen } ?? walkways.first
    }

    /// The height of the ground below the pet.
    public func ground(in walkways: [Walkway]) -> CGFloat? {
        guard let walkway = walkway(in: walkways) else { return nil }
        guard let old = walkways.first(where: { $0.screen == leaving }) else { return walkway.y }
        return ground(at: x, from: old, to: walkway)
    }

    /// Moves the pet with the cursor, onto whichever screen the cursor is on.
    public mutating func carry(to point: CGPoint, walkways: [Walkway]) {
        guard let walkway = walkways.first(where: { $0.frame.contains(point) }) ?? walkway(in: walkways) else { return }
        settle(on: walkway, in: walkways)
        isHeld = true
        leaving = nil
        isThrown = false
        stop()
        pose = .sit
        x = clamp(point.x, to: walkway.span)
        flight = Flight(height: max(0, point.y - walkway.y - size / 2))
    }

    /// Lets go of the pet, which flies off if the cursor was moving at `speed`.
    public mutating func drop(speed: CGVector = .zero) {
        isHeld = false
        isThrown = flight.launch(at: speed)
    }

    private mutating func settle(on walkway: Walkway, in walkways: [Walkway]) {
        screen = walkway == walkways.first ? nil : walkway.screen
    }

    private mutating func fall(elapsed: Double, over walkway: Walkway?) {
        guard !isHeld && flight.isActive else { return }
        let hasLanded = flight.fall(elapsed: elapsed, bounces: isThrown)
        if isThrown, let walkway {
            if flight.drift != 0 { facingLeft = flight.drift < 0 }
            flight.move(&x, elapsed: elapsed, over: walkway, size: size)
        }
        if hasLanded && isThrown {
            isThrown = false
            shakeRemaining = Self.shakeSeconds
        }
    }

    private mutating func walk<Random: RandomNumberGenerator>(
        to destination: CGFloat, elapsed: Double, using random: inout Random
    ) {
        let gap = destination - x
        // A resting pet has long updates, and would leap forward if its first step used all of one.
        let elapsed = pose == .walk ? elapsed : min(elapsed, UpdateRate.moving)
        let step = profile.walkSpeed * speedMultiplier * pace * CGFloat(elapsed)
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
        in span: ClosedRange<CGFloat>, others: [Pet], using random: inout Random
    ) {
        let choice = spot(in: span, others: others, using: &random)
        if abs(choice - x) >= size / 2 {
            destination = choice
        } else {
            restRemaining = .random(in: restSeconds, using: &random)   // too close to bother
        }
    }

    /// A random place to rest, clear of the other pets.
    private func spot<Random: RandomNumberGenerator>(
        in span: ClosedRange<CGFloat>, others: [Pet], using random: inout Random
    ) -> CGFloat {
        clearSpot(near: clamp(.random(in: span, using: &random), to: span), in: span, others: others)
    }

    /// Walks towards another screen, dropping to lower ground and jumping to higher ground on the way.
    /// The normal rules take over when the pet reaches ground it can rest on.
    private mutating func cross<Random: RandomNumberGenerator>(
        elapsed: Double, walkways: [Walkway], mode: Mode, using random: inout Random
    ) {
        guard let old = walkways.first(where: { $0.screen == leaving }), let new = walkway(in: walkways),
              old.touches(new), let destination else {
            leaving = nil   // a screen was disconnected or moved
            self.destination = nil
            return
        }
        if mode == .focus && isOnGround && clamp(x, to: old.span) == x {
            leaving = nil   // hasn't left yet, so nap here
            self.destination = nil
            settle(on: old, in: walkways)
            return
        }

        let ground = ground(at: x, from: old, to: new)
        if isOnGround && !flight.isActive { jumpIfNeeded(towards: destination, ground: ground, from: old, to: new) }
        var next = self
        next.walk(to: destination, elapsed: elapsed, using: &random)
        let rise = self.ground(at: next.x, from: old, to: new) - ground
        if rise > height + 1 {
            pose = .walk   // still below a ledge, so wait for the jump to clear it
            facingLeft = next.facingLeft
            return
        }
        self = next
        flight.height = max(0, height - rise)
        if self.destination == nil || clamp(x, to: new.span) == x { leaving = nil }
    }

    /// Jumps just early enough to be at the top of the jump when the pet reaches a ledge.
    private mutating func jumpIfNeeded(towards destination: CGFloat, ground: CGFloat, from old: Walkway, to new: Walkway) {
        let speed = profile.walkSpeed * speedMultiplier
        let direction: CGFloat = destination < x ? -1 : 1
        for distance in stride(from: 0, through: speed * 2, by: 2) {
            let rise = self.ground(at: x + direction * distance, from: old, to: new) - ground
            guard rise > 1 else { continue }
            let jumpSpeed = (2 * Flight.gravity * (rise + Self.jumpClearance)).squareRoot()
            if distance <= speed * jumpSpeed / Flight.gravity { flight.rise = jumpSpeed }
            return
        }
    }

    /// The highest ground under the pet's whole width, so that it never sinks into a ledge.
    private func ground(at x: CGFloat, from old: Walkway, to new: Walkway) -> CGFloat {
        let body = (x - size / 2)...(x + size / 2)
        return [old, new].compactMap { $0.ground(under: body) }.max() ?? new.y
    }

    /// The closest place to `point` that doesn't overlap another pet, or `point` itself if it is already clear.
    /// On a Dock too short for that, pets may overlap a little.
    private func clearSpot(near point: CGFloat, in span: ClosedRange<CGFloat>, others: [Pet]) -> CGFloat {
        guard !others.isEmpty else { return point }
        // Each pet blocks at most twice the gap, so there is always room with the smaller limit.
        let room = max(0, span.upperBound - span.lowerBound - size)
        for limit in [.infinity, room / CGFloat(2 * others.count)] {
            let blocks = others.map { (centre: $0.restPoint, gap: min(gap(to: $0), limit)) }
            let spots = [point] + blocks.flatMap { [$0.centre - $0.gap, $0.centre + $0.gap] }
            let clear = spots.filter { spot in
                abs(clamp(spot, to: span) - spot) < 0.01 && blocks.allSatisfy { abs($0.centre - spot) > $0.gap - 0.01 }
            }
            if let nearest = clear.min(by: { abs($0 - point) < abs($1 - point) }) { return nearest }
        }
        return point
    }

    /// How far apart the centres of two pets are when they sit side by side.
    func gap(to other: Pet) -> CGFloat { (size + other.size) / 2 }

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
    func clamp(_ value: CGFloat, to span: ClosedRange<CGFloat>) -> CGFloat { span.clamp(value, width: size) }
}
