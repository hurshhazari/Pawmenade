import CoreGraphics

/// Works out how fast the cursor was going when it let go.
public struct DragSpeed {
    private static let window = 0.1
    private var points: [(time: Double, point: CGPoint)] = []

    public init() {}

    public mutating func add(_ point: CGPoint, at time: Double) {
        points.append((time, point))
        points.removeAll { time - $0.time > Self.window }
    }

    /// Points per second, or zero if the cursor had stopped.
    public func speed(at time: Double) -> CGVector {
        let recent = points.filter { time - $0.time <= Self.window }
        guard let first = recent.first, let last = recent.last, last.time > first.time else { return .zero }
        let seconds = CGFloat(last.time - first.time)
        return CGVector(dx: (last.point.x - first.point.x) / seconds, dy: (last.point.y - first.point.y) / seconds)
    }
}
