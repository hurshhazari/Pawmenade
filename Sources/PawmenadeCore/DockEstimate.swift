import CoreGraphics

/// Works out how much room the Dock takes up. macOS has no public API for this.
///
/// ponytail: ignores minimized windows, and icons that shrink when the Dock is full.
/// Read the exact frame with the Accessibility API if this isn't close enough.
public struct DockEstimate: Equatable {
    // Measured on macOS 27 with 51-point icons, where each icon added 55 points and
    // the separators and end padding added 66.
    private static let widthPerIcon: CGFloat = 1.08
    private static let extraWidth: CGFloat = 1.3
    /// Not measured. Raise it if the pet covers the icons of a hidden Dock when it opens.
    private static let heightPerIcon: CGFloat = 1.4

    public let width: CGFloat
    public let height: CGFloat

    public init(iconSize: CGFloat, iconCount: Int, widthAdjustment: CGFloat = 0) {
        width = max(0, iconSize * (CGFloat(iconCount) * Self.widthPerIcon + Self.extraWidth) + widthAdjustment)
        height = iconSize * Self.heightPerIcon
    }

    /// The horizontal span of a bottom Dock, which macOS centres on the screen.
    public func span(on screen: CGRect) -> ClosedRange<CGFloat> {
        let half = min(width, screen.width) / 2
        return (screen.midX - half)...(screen.midX + half)
    }
}
