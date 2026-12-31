import Foundation

/// Hides the pet for an hour.
public struct QuietMode {
    private static let duration: TimeInterval = 60 * 60

    public private(set) var endsAt: Date?

    /// Pass the saved end date to carry on after a relaunch.
    public init(endsAt: Date? = nil) { self.endsAt = endsAt }

    public mutating func start(at now: Date) { endsAt = now.addingTimeInterval(Self.duration) }
    public mutating func stop() { endsAt = nil }

    public func isActive(at now: Date) -> Bool {
        guard let secondsLeft = endsAt?.timeIntervalSince(now) else { return false }
        // More than an hour left means the clock was changed. Don't hide the pet for days.
        return secondsLeft > 0 && secondsLeft <= Self.duration
    }
}
