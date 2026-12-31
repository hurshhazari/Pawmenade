import CoreGraphics
import Foundation

/// The games pets play with the user and each other. Only one happens at a time.
/// Pets are known by their place in the list, so end the game when the list changes.
public struct Play {
    /// Something a pet says.
    public struct Line: Equatable {
        public let pet: Int
        public let text: String
    }

    /// Things pets do that the user didn't ask for.
    public enum Surprise: String { case crime, meeting }

    private enum Scene {
        case treat(refusedBy: Set<Int>)
        /// `target` is where a thrown ball was let go, and where a dog brings it back to.
        case ball(target: CGFloat?, hasLanded: Bool, carrier: Int?)
        /// The cat pushes the mug `pushes` more times, towards the end in `direction`.
        case crime(cat: Int, direction: CGFloat, pushes: Int, step: CrimeStep)
        case meeting(guest: Int, host: Int, hasMet: Bool)
        case chase(runner: Int, chaser: Int, direction: CGFloat)
    }

    private enum CrimeStep { case approach, look, push, fall, broken }

    private static let treatHeight: CGFloat = 200
    private static let treatSeconds = 20.0
    private static let ballSeconds = 60.0
    private static let longestSurprise = 60.0
    private static let crimeChance = 1.0 / 60
    private static let meetingChance = 1.0 / 20
    private static let crimeInterval: TimeInterval = 3_600
    /// Nobody is watching after this many seconds without input.
    private static let audienceSeconds = 60.0
    /// How close a pet's centre gets to a toy, as a share of the pet's size.
    private static let reach: CGFloat = 0.4
    private static let mouth = CGVector(dx: 0.38, dy: 0.3)
    /// From the centre of a cat to the centre of the mug it pushes, and the length of all three pushes.
    private static let pawReach: CGFloat = 0.55
    private static let pushLength: CGFloat = 0.95

    public private(set) var toy: Toy?
    private var scene: Scene?
    /// Which pet's ground the game is on, and that ground's screen.
    private var place: (pet: Int, screen: UInt32)?
    /// Seconds since the current part of the game began.
    private var clock = 0.0
    private var sceneSeconds = 0.0
    private var lastCrime: Date?
    private var wasWalking: [Bool] = []

    public init() {}

    public var isPlayingBall: Bool {
        if case .ball = scene { return true }
        return false
    }

    public mutating func end() {
        scene = nil
        toy = nil
        place = nil
    }

    /// Stops a surprise if the user touches a pet that is part of it.
    public mutating func interrupt(pet: Int) {
        switch scene {
        case .crime(pet, _, _, _), .meeting(pet, _, _), .meeting(_, pet, _), .chase(pet, _, _), .chase(_, pet, _): end()
        default: break
        }
    }

    // MARK: Games the user starts

    public mutating func giveTreat<Random: RandomNumberGenerator>(
        to pets: [Pet], walkways: [[Walkway]], using random: inout Random
    ) {
        guard let ground = begin(.treat(refusedBy: []), at: 0, pets: pets, walkways: walkways) else { return }
        let x = ground.span.clamp(.random(in: ground.span, using: &random), width: pets[0].size)
        toy = Toy(.treat, size: pets[0].size / 3, x: x, height: Self.treatHeight, on: ground)
    }

    public mutating func startBall(with pets: [Pet], walkways: [[Walkway]]) {
        guard let ground = begin(.ball(target: nil, hasLanded: false, carrier: nil), at: 0, pets: pets, walkways: walkways)
        else { return }
        let pet = pets[0], size = pet.size / 3
        let side = pet.farEnd(of: ground.span) < pet.x ? -pet.size : pet.size
        toy = Toy(.ball, size: size, x: ground.span.clamp(pet.x + side * 0.7, width: size), height: size, on: ground)
    }

    /// Moves the ball with the cursor.
    public mutating func carryBall(to point: CGPoint, walkways: [[Walkway]]) {
        guard isPlayingBall, var ball = toy, let ground = ground(in: walkways) else { return }
        ball.isHeld = true
        ball.x = ground.span.clamp(point.x, width: ball.size)
        ball.flight = Flight(height: min(max(0, point.y - ground.y - ball.size / 2), ground.frame.maxY - ground.y - ball.size))
        toy = ball
        scene = .ball(target: nil, hasLanded: false, carrier: nil)
        clock = 0
    }

    public mutating func dropBall(speed: CGVector) {
        guard isPlayingBall, var ball = toy, ball.isHeld else { return }
        ball.isHeld = false
        let isThrow = ball.flight.launch(at: speed)
        toy = ball
        scene = .ball(target: isThrow ? ball.x : nil, hasLanded: false, carrier: nil)
        clock = 0
    }

    // MARK: Surprises

    /// Starts a surprise with the first pets that can take part. Returns whether there were any.
    public mutating func start(_ surprise: Surprise, pets: inout [Pet], walkways: [[Walkway]]) -> Bool {
        pets.indices.contains { start(surprise, by: $0, pets: &pets, walkways: walkways) }
    }

    /// When focus starts, friends on the same ground walk to each other before they nap.
    public mutating func settleFriends(_ pets: inout [Pet], walkways: [[Walkway]]) {
        end()
        for guest in pets.indices {
            for host in pets.indices.prefix(guest) where pets[guest].profile.isFriend(of: pets[host].profile) {
                guard let spot = spot(for: guest, beside: host, pets: pets, walkways: walkways) else { continue }
                pets[host].stay(for: 0)
                pets[guest].go(to: spot, isSettling: true)
                return
            }
        }
    }

    // MARK: Update

    /// Moves the game forward, after the pets have moved. Returns what the pets say.
    public mutating func update<Random: RandomNumberGenerator>(
        elapsed: Double, now: Date, pets: inout [Pet], walkways: [[Walkway]], mode: Pet.Mode,
        hasSurprises: Bool, idleSeconds: Double, using random: inout Random
    ) -> [Line] {
        let startedWalking = pets.indices.filter { pets[$0].isWalking && wasWalking.count == pets.count && !wasWalking[$0] }
        wasWalking = pets.map(\.isWalking)
        guard mode != .focus else {
            end()
            return []
        }
        guard let scene else {
            guard hasSurprises, idleSeconds < Self.audienceSeconds else { return [] }
            for pet in startedWalking where pets[pet].isFree && !pets[pet].isRunning {
                if Double.random(in: 0..<1, using: &random) < Self.crimeChance,
                   now.timeIntervalSince(lastCrime ?? .distantPast) >= Self.crimeInterval,
                   start(.crime, by: pet, pets: &pets, walkways: walkways) {
                    lastCrime = now
                    break
                }
                if Double.random(in: 0..<1, using: &random) < Self.meetingChance,
                   start(.meeting, by: pet, pets: &pets, walkways: walkways) { break }
            }
            return []
        }
        guard let ground = ground(in: walkways) else {
            end()   // the screen was disconnected
            return []
        }
        clock += elapsed
        sceneSeconds += elapsed
        let players = pets.indices.filter { pets[$0].isFree && pets[$0].walkway(in: walkways[$0]) == ground }

        switch scene {
        case .treat(let refusedBy):
            return updateTreat(refusedBy: refusedBy, elapsed: elapsed, players: players, pets: &pets, ground: ground, using: &random)
        case .ball(let target, let hasLanded, let carrier):
            updateBall(target: target, hasLanded: hasLanded, carrier: carrier, elapsed: elapsed, players: players, pets: &pets, ground: ground)
            return []
        case .crime(let cat, let direction, let pushes, let step):
            guard hasSurprises, sceneSeconds < Self.longestSurprise, players.contains(cat) else { break }
            return updateCrime(cat: cat, direction: direction, pushes: pushes, step: step, elapsed: elapsed, pets: &pets, ground: ground)
        case .meeting(let guest, let host, let hasMet):
            guard hasSurprises, sceneSeconds < Self.longestSurprise, players.contains(guest), players.contains(host) else { break }
            return updateMeeting(guest: guest, host: host, hasMet: hasMet, pets: &pets, ground: ground, using: &random)
        case .chase(let runner, let chaser, let direction):
            guard hasSurprises, sceneSeconds < Self.longestSurprise, players.contains(runner), players.contains(chaser) else { break }
            updateChase(runner: runner, chaser: chaser, direction: direction, pets: &pets)
            return []
        }
        end()
        return []
    }

    private mutating func updateTreat<Random: RandomNumberGenerator>(
        refusedBy: Set<Int>, elapsed: Double, players: [Int], pets: inout [Pet], ground: Walkway, using random: inout Random
    ) -> [Line] {
        guard clock < Self.treatSeconds, var treat = toy else {
            end()
            return []
        }
        treat.ground = ground.y
        _ = treat.update(elapsed: elapsed, over: ground)
        toy = treat

        let hungry = players.filter { !refusedBy.contains($0) }
        let inReach = hungry.filter { abs(pets[$0].x - treat.x) <= pets[$0].size * Self.reach }
        for pet in hungry where !pets[pet].isHappy {
            if inReach.contains(pet) {
                pets[pet].stay(for: 0.6)
                pets[pet].face(treat.x)
            } else if pets[pet].profile.treatRefusalChance > 0 {
                pets[pet].go(to: treat.x)   // not going to run for it
            } else {
                pets[pet].run(to: treat.x)
            }
        }
        guard !treat.isMoving, let eater = inReach.min(by: { abs(pets[$0].x - treat.x) < abs(pets[$1].x - treat.x) })
        else { return [] }
        if Double.random(in: 0..<1, using: &random) < pets[eater].profile.treatRefusalChance {
            pets[eater].walkOff()
            scene = .treat(refusedBy: refusedBy.union([eater]))
            return [Line(pet: eater, text: "...")]
        }
        for pet in hungry { pets[pet].stay(for: 0) }
        pets[eater].enjoy()
        end()
        return [Line(pet: eater, text: "Yum!")]
    }

    private mutating func updateBall(
        target: CGFloat?, hasLanded: Bool, carrier: Int?, elapsed: Double, players: [Int], pets: inout [Pet], ground: Walkway
    ) {
        guard var ball = toy, ball.isHeld || clock < Self.ballSeconds else {
            end()
            return
        }
        defer { if scene != nil { toy = ball } }
        ball.ground = ground.y
        var (target, hasLanded, carrier) = (target, hasLanded, carrier)

        if let dog = carrier, let home = target, players.contains(dog) {
            let goal = pets[dog].clamp(home, to: ground.span)
            if abs(pets[dog].x - goal) < 1 {
                pets[dog].enjoy()
                (target, carrier) = (nil, nil)
                clock = 0
            } else if !pets[dog].isHappy {
                pets[dog].go(to: goal)
            }
            let side: CGFloat = pets[dog].facingLeft ? -1 : 1
            ball.x = ground.span.clamp(pets[dog].x + side * pets[dog].size * Self.mouth.dx, width: ball.size)
            ball.flight = Flight(height: pets[dog].size * Self.mouth.dy)
        } else {
            if carrier != nil { (target, carrier) = (nil, nil) }   // picked up or clicked, so the ball falls
            _ = ball.update(elapsed: elapsed, over: ground)
            hasLanded = hasLanded || ball.flight.height == 0
            let dogs = players.filter { pets[$0].profile.species == .dog && !pets[$0].isHappy }
            if target != nil && hasLanded {
                for dog in dogs { pets[dog].run(to: ball.x) }
                if ball.flight.height < ball.size {
                    carrier = dogs.filter { abs(pets[$0].x - ball.x) <= pets[$0].size * Self.reach }
                        .min { abs(pets[$0].x - ball.x) < abs(pets[$1].x - ball.x) }
                }
                if let carrier {
                    for dog in dogs where dog != carrier { pets[dog].stay(for: 0) }
                    ball.flight = Flight()
                }
            }
        }
        let isChase = target != nil && hasLanded && carrier == nil
        for pet in players where pet != carrier && !(isChase && pets[pet].profile.species == .dog) {
            pets[pet].watch(ball.x)
        }
        scene = .ball(target: target, hasLanded: hasLanded, carrier: carrier)
    }

    private mutating func updateCrime(
        cat: Int, direction: CGFloat, pushes: Int, step: CrimeStep, elapsed: Double, pets: inout [Pet], ground: Walkway
    ) -> [Line] {
        guard var mug = toy, pets[cat].pose != .sleep || step == .broken else {
            end()
            return []
        }
        defer { if scene != nil { toy = mug } }
        func next(_ step: CrimeStep, pushes: Int) {
            scene = .crime(cat: cat, direction: direction, pushes: pushes, step: step)
            clock = 0
        }
        let size = pets[cat].size
        switch step {
        case .approach, .push:
            mug.ground = ground.y
            if step == .push { mug.x = pets[cat].x + direction * size * Self.pawReach }
            guard !pets[cat].isWalking else { return [] }
            pets[cat].face(mug.x)
            if step == .push && pushes == 0 {
                // Off the end of the Dock, or just over on its side where there is nothing to fall from.
                mug.flight = Flight(height: max(0, ground.y - ground.frame.minY), rise: 120, drift: direction * 60)
                mug.ground = min(ground.y, ground.frame.minY)
                next(.fall, pushes: 0)
            } else {
                next(.look, pushes: pushes)
            }
        case .look:
            mug.ground = ground.y
            if clock < 2 {
                pets[cat].stay(for: 0.6)
            } else {
                pets[cat].go(to: pets[cat].x + direction * size * Self.pushLength / 3, pace: 0.3)
                next(.push, pushes: pushes - 1)
            }
        case .fall:
            pets[cat].stay(for: 0.6)
            let floor = Walkway(screen: ground.screen, bottomOf: ground.frame)
            guard mug.update(elapsed: elapsed, over: floor, bounces: false) else { return [] }
            mug.isBroken = true
            mug.flight = Flight()
            pets[cat].walkOff()
            next(.broken, pushes: 0)
            return [Line(pet: cat, text: "...")]
        case .broken:
            if clock > 3 { end() }
        }
        return []
    }

    private mutating func updateMeeting<Random: RandomNumberGenerator>(
        guest: Int, host: Int, hasMet: Bool, pets: inout [Pet], ground: Walkway, using random: inout Random
    ) -> [Line] {
        let areFriends = pets[guest].profile.isFriend(of: pets[host].profile)
        let species = [pets[guest].profile.species, pets[host].profile.species]
        if !hasMet {
            pets[host].stay(for: 0.6)
            guard !pets[guest].isWalking else { return [] }
            guard abs(abs(pets[guest].x - pets[host].x) - pets[guest].gap(to: pets[host])) < 2 else {
                end()   // stopped on the way
                return []
            }
            scene = .meeting(guest: guest, host: host, hasMet: true)
            clock = 0
            for (pet, other) in [(guest, host), (host, guest)] {
                if areFriends { pets[pet].enjoy() } else { pets[pet].stay(for: 2) }
                pets[pet].face(pets[other].x)
            }
            if areFriends { return [Line(pet: guest, text: "♥")] }
            if species[0] != species[1], Bool.random(using: &random) {
                return [Line(pet: species[0] == .cat ? guest : host, text: "...")]
            }
            return [Line(pet: guest, text: "Sniff sniff")]
        }
        guard clock > 2 else { return [] }
        guard species == [.dog, .dog], Bool.random(using: &random) else {
            end()
            return []
        }
        // Away from the chaser, unless there is no room to run that way.
        var (runner, chaser) = (guest, host)
        func room(_ pet: Int, from other: Int) -> CGFloat {
            abs(pets[pet].clamp(pets[pet].x < pets[other].x ? ground.span.lowerBound : ground.span.upperBound, to: ground.span) - pets[pet].x)
        }
        if room(host, from: guest) > room(guest, from: host) { (runner, chaser) = (host, guest) }
        let direction: CGFloat = pets[runner].x < pets[chaser].x ? -1 : 1
        pets[runner].run(to: direction < 0 ? ground.span.lowerBound : ground.span.upperBound)
        scene = .chase(runner: runner, chaser: chaser, direction: direction)
        return []
    }

    private mutating func updateChase(runner: Int, chaser: Int, direction: CGFloat, pets: inout [Pet]) {
        let gap = pets[chaser].gap(to: pets[runner])
        if (pets[runner].x - pets[chaser].x) * direction > gap + 1 { pets[chaser].run(to: pets[runner].x - direction * gap) }
        if !pets[runner].isWalking && !pets[chaser].isWalking { end() }
    }

    // MARK: Setting up

    private mutating func begin(_ scene: Scene, at pet: Int, pets: [Pet], walkways: [[Walkway]]) -> Walkway? {
        guard pets.indices.contains(pet), let ground = pets[pet].walkway(in: walkways[pet]) else { return nil }
        end()
        self.scene = scene
        place = (pet, ground.screen)
        clock = 0
        sceneSeconds = 0
        return ground
    }

    private func ground(in walkways: [[Walkway]]) -> Walkway? {
        guard let place, walkways.indices.contains(place.pet) else { return nil }
        return walkways[place.pet].first { $0.screen == place.screen }
    }

    private mutating func start(_ surprise: Surprise, by pet: Int, pets: inout [Pet], walkways: [[Walkway]]) -> Bool {
        guard pets[pet].isFree, pets[pet].pose != .sleep else { return false }
        switch surprise {
        case .crime:
            guard pets[pet].profile.species == .cat, let ground = pets[pet].walkway(in: walkways[pet]),
                  ground.span.upperBound - ground.span.lowerBound >= pets[pet].size * 3 else { return false }
            let size = pets[pet].size
            let direction: CGFloat = pets[pet].farEnd(of: ground.span) < pets[pet].x ? 1 : -1
            let end = direction > 0 ? ground.span.upperBound : ground.span.lowerBound
            // The last push takes the cat to the end, and the mug just past it.
            let start = end - direction * size * (0.5 + Self.pushLength)
            guard begin(.crime(cat: pet, direction: direction, pushes: 3, step: .approach), at: pet, pets: pets, walkways: walkways) != nil
            else { return false }
            toy = Toy(.mug, size: size / 3, x: start + direction * size * Self.pawReach, on: ground)
            pets[pet].go(to: start)
            return true
        case .meeting:
            for host in pets.indices where host != pet && pets[host].pose == .sit {
                guard let spot = spot(for: pet, beside: host, pets: pets, walkways: walkways),
                      begin(.meeting(guest: pet, host: host, hasMet: false), at: pet, pets: pets, walkways: walkways) != nil
                else { continue }
                pets[pet].go(to: spot)
                pets[host].stay(for: 0.6)
                return true
            }
            return false
        }
    }

    /// The nearest clear place right beside another pet on the same ground.
    private func spot(for guest: Int, beside host: Int, pets: [Pet], walkways: [[Walkway]]) -> CGFloat? {
        guard pets[guest].isFree, pets[host].isFree, let ground = pets[guest].walkway(in: walkways[guest]),
              pets[host].walkway(in: walkways[host]) == ground else { return nil }
        let gap = pets[guest].gap(to: pets[host])
        let others = pets.indices.filter { $0 != guest && $0 != host && pets[$0].walkway(in: walkways[$0]) == ground }
        return [pets[host].x - gap, pets[host].x + gap].filter { spot in
            abs(pets[guest].clamp(spot, to: ground.span) - spot) < 0.01
                && others.allSatisfy { abs(pets[$0].restPoint - spot) > pets[guest].gap(to: pets[$0]) - 0.01 }
        }.min { abs($0 - pets[guest].x) < abs($1 - pets[guest].x) }
    }
}
