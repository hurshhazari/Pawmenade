import AppKit

/// Draws the dog and its speech bubble, and reports clicks and drags.
final class DogView: NSView {
    var image: CGImage? { didSet { if image !== oldValue { needsDisplay = true } } }
    var facingLeft = false { didSet { if facingLeft != oldValue { needsDisplay = true } } }
    var dogSize: CGFloat = 0 { didSet { if dogSize != oldValue { needsDisplay = true } } }
    var speech: String? { didSet { if speech != oldValue { needsDisplay = true } } }
    var onClick: () -> Void = {}
    var onDrag: (NSPoint) -> Void = { _ in }
    var onDrop: () -> Void = {}
    private var dragged = false

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        if let image {
            context.saveGState()
            context.interpolationQuality = .none   // keeps the pixels sharp
            if facingLeft {
                context.translateBy(x: bounds.width, y: 0)
                context.scaleBy(x: -1, y: 1)
            }
            context.draw(image, in: CGRect(x: (bounds.width - dogSize) / 2, y: 0, width: dogSize, height: dogSize))
            context.restoreGState()
        }
        if let speech {
            let text = NSAttributedString(string: speech, attributes: [
                .font: NSFont.monospacedSystemFont(ofSize: 11, weight: .semibold),
                .foregroundColor: NSColor.black,
            ])
            let size = text.size()
            let bubble = NSRect(x: (bounds.width - size.width) / 2 - 8, y: bounds.height - size.height - 8,
                                width: size.width + 16, height: size.height + 6)
            NSColor.white.setFill()
            NSBezierPath(roundedRect: bubble, xRadius: 5, yRadius: 5).fill()
            text.draw(at: NSPoint(x: bubble.minX + 8, y: bubble.minY + 3))
        }
    }

    override func mouseDown(with event: NSEvent) { dragged = false }
    override func mouseDragged(with event: NSEvent) {
        dragged = true
        onDrag(NSEvent.mouseLocation)
    }
    override func mouseUp(with event: NSEvent) { dragged ? onDrop() : onClick() }
    override func rightMouseDown(with event: NSEvent) {
        if let menu { NSMenu.popUpContextMenu(menu, with: event, for: self) }
    }
}
