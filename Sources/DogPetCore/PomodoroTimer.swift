import Foundation

/// A focus session followed by a break. Stores when the phase ends rather than
/// counting down, so it stays right while the Mac sleeps.
public struct PomodoroTimer {
    public enum Phase { case idle, focus, onBreak }

    /// Changing these leaves the current phase alone.
    public var focusMinutes: Double
    public var breakMinutes: Double
    private var endsAt = Date.distantFuture
    public private(set) var phase = Phase.idle

    public init(focusMinutes: Double, breakMinutes: Double) {
        self.focusMinutes = focusMinutes
        self.breakMinutes = breakMinutes
    }

    public mutating func startFocus(at now: Date) {
        phase = .focus
        endsAt = now.addingTimeInterval(focusMinutes * 60)
    }

    public mutating func stop() {
        phase = .idle
        endsAt = .distantFuture
    }

    /// Moves to the next phase if this one is over. Returns whether it did.
    public mutating func update(now: Date) -> Bool {
        guard now >= endsAt else { return false }
        if phase == .focus {
            phase = .onBreak
            endsAt = now.addingTimeInterval(breakMinutes * 60)   // from now, so waking the Mac late still gives a full break
        } else {
            stop()
        }
        return true
    }

    /// Rounded up, so the last minute reads as 1 rather than 0.
    public func minutesLeft(at now: Date) -> Int {
        guard phase != .idle else { return 0 }
        return max(0, Int((endsAt.timeIntervalSince(now) / 60).rounded(.up)))
    }
}
