import CoreGraphics

/// Tells a stroke, back and forth, from a cursor that is only passing by.
public struct StrokeDetector {
    /// Shorter movements are a shaky hand.
    private static let shortestRub: CGFloat = 10
    private static let longestStroke = 1.5

    private var direction: CGFloat = 0
    /// The furthest the cursor has gone in the current direction.
    private var furthest: CGFloat?
    private var lastTurn: Double?

    public init() {}

    /// Takes the cursor's position and the time in seconds. Returns whether this completes a stroke.
    public mutating func move(to x: CGFloat, at time: Double) -> Bool {
        guard let furthest else {
            self.furthest = x
            return false
        }
        let distance = x - furthest
        if distance * direction > 0 { self.furthest = x }
        guard distance * direction <= 0, abs(distance) >= Self.shortestRub else { return false }
        let isTurn = direction != 0
        direction = distance < 0 ? -1 : 1
        self.furthest = x
        guard isTurn else { return false }
        if let lastTurn, time - lastTurn <= Self.longestStroke {
            self.lastTurn = nil
            return true
        }
        lastTurn = time
        return false
    }
}
