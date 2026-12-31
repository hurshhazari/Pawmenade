import CoreGraphics

/// Where the dog is and what it is doing. Knows nothing about windows or drawing.
public struct Dog {
    private static let gravity: CGFloat = 900
    private static let hopSpeed: CGFloat = 260

    private let size: CGFloat
    private let walkSpeed: CGFloat
    private let napAfterSeconds: Double

    /// Horizontal centre of the dog, in screen coordinates.
    public private(set) var x: CGFloat
    /// Distance above the ground.
    public private(set) var height: CGFloat = 0
    public private(set) var pose = Pose.sit
    public private(set) var facingLeft = false
    public private(set) var isHeld = false
    public var followsCursor = true
    private var fallSpeed: CGFloat = 0

    public var isOnGround: Bool { !isHeld && height == 0 }

    public init(x: CGFloat, size: CGFloat, walkSpeed: CGFloat, napAfterSeconds: Double) {
        self.x = x
        self.size = size
        self.walkSpeed = walkSpeed
        self.napAfterSeconds = napAfterSeconds
    }

    /// Moves the dog forward in time by `elapsed` seconds.
    public mutating func update(elapsed: Double, area: CGRect, cursorX: CGFloat, idleSeconds: Double) {
        fall(elapsed: elapsed)
        guard isOnGround else { return }

        let gap = clamp(cursorX, to: area) - x
        // Start walking only when well away, stop when close. Avoids jittering.
        let farEnough = abs(gap) > (pose == .walk ? 30 : 110)

        if idleSeconds > napAfterSeconds {
            pose = .sleep
        } else if followsCursor && farEnough {
            pose = .walk
            facingLeft = gap < 0
            x += (gap < 0 ? -1 : 1) * min(abs(gap), walkSpeed * CGFloat(elapsed))
        } else {
            pose = .sit
        }
    }

    public mutating func hop() {
        if height == 0 { fallSpeed = Self.hopSpeed }
    }

    public mutating func carry(to point: CGPoint, in area: CGRect) {
        isHeld = true
        fallSpeed = 0
        pose = .sit
        x = clamp(point.x, to: area)
        height = max(0, point.y - area.minY - size / 2)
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

    /// Keeps the whole dog, not just its centre, inside `area`.
    private func clamp(_ value: CGFloat, to area: CGRect) -> CGFloat {
        min(max(value, area.minX + size / 2), area.maxX - size / 2)
    }
}
