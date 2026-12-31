import AppKit
import PawmenadeCore

/// Shows the pet and its speech bubble, and reports clicks, drags and strokes.
final class PetView: NSView {
    var image: CGImage? {
        get { sprite.image }
        set { sprite.image = newValue }
    }
    var facingLeft: Bool {
        get { sprite.facingLeft }
        set { sprite.facingLeft = newValue }
    }
    var petSize: CGFloat = 0 {
        didSet {
            guard petSize != oldValue else { return }
            sprite.frame = petFrame
            updateTrackingAreas()
        }
    }
    var speech: String? { didSet { if speech != oldValue { needsDisplay = true } } }
    var onClick: () -> Void = {}
    var onDrag: (NSPoint) -> Void = { _ in }
    /// Called with the cursor's speed.
    var onDrop: (CGVector) -> Void = { _ in }
    var onStroke: () -> Void = {}
    /// A click with a slightly shaky hand is still a click.
    private static let dragThreshold: CGFloat = 4
    /// Height above the pet for a speech bubble with two lines of text.
    static let speechRoom: CGFloat = 42
    private static let speechTextHeight: CGFloat = 28
    private static let speechStyle: NSParagraphStyle = {
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        return style
    }()
    private let sprite = SpriteView(frame: .zero)
    private var pressedAt = NSPoint.zero
    private var dragged = false
    private var dragSpeed = DragSpeed()
    private var strokes = StrokeDetector()

    private var petFrame: NSRect { NSRect(x: (bounds.width - petSize) / 2, y: 0, width: petSize, height: petSize) }

    override init(frame: NSRect) {
        super.init(frame: frame)
        addSubview(sprite)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        sprite.frame = petFrame
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        if let speech {
            let text = NSAttributedString(string: speech, attributes: [
                .font: NSFont.monospacedSystemFont(ofSize: 11, weight: .semibold),
                .foregroundColor: NSColor.black,
                .paragraphStyle: Self.speechStyle,
            ])
            let options: NSString.DrawingOptions = [.usesLineFragmentOrigin, .truncatesLastVisibleLine]   // ends long text with "…"
            let limit = NSSize(width: bounds.width - 16, height: Self.speechTextHeight)
            var size = text.boundingRect(with: limit, options: options).size
            size.width = min(size.width.rounded(.up), limit.width)
            let bubble = NSRect(x: (bounds.width - size.width) / 2 - 8, y: petSize + 6,
                                width: size.width + 16, height: size.height + 6)
            NSColor.white.setFill()
            NSBezierPath(roundedRect: bubble, xRadius: 5, yRadius: 5).fill()
            text.draw(with: NSRect(x: bubble.minX + 8, y: bubble.minY + 3, width: size.width, height: size.height), options: options)
        }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: petFrame, options: [.mouseMoved, .activeAlways], owner: self))
    }

    override func mouseMoved(with event: NSEvent) {
        if strokes.move(to: NSEvent.mouseLocation.x, at: event.timestamp) { onStroke() }
    }

    override func mouseDown(with event: NSEvent) {
        dragged = false
        pressedAt = NSEvent.mouseLocation
        dragSpeed = DragSpeed()
    }

    override func mouseDragged(with event: NSEvent) {
        let point = NSEvent.mouseLocation
        dragSpeed.add(point, at: event.timestamp)
        guard dragged || hypot(point.x - pressedAt.x, point.y - pressedAt.y) >= Self.dragThreshold else { return }
        dragged = true
        onDrag(point)
    }

    override func mouseUp(with event: NSEvent) { dragged ? onDrop(dragSpeed.speed(at: event.timestamp)) : onClick() }
    override func rightMouseDown(with event: NSEvent) {
        if let menu { NSMenu.popUpContextMenu(menu, with: event, for: self) }
    }
}

/// Lets the graphics hardware scale the pet, which uses less CPU than drawing it.
///
/// The image must be the contents of the view's own layer. With a sublayer, macOS gives the app every click
/// on the whole square, and not only those on the pet.
private final class SpriteView: NSView {
    var image: CGImage? { didSet { if image !== oldValue { needsDisplay = true } } }
    var facingLeft = false { didSet { if facingLeft != oldValue { needsDisplay = true } } }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override var wantsUpdateLayer: Bool { true }

    override func updateLayer() {
        layer?.magnificationFilter = .nearest   // keeps the pixels sharp
        layer?.minificationFilter = .nearest
        layer?.contents = facingLeft ? image.flatMap(mirrored) : image
    }

    /// Leaves clicks to the pet's view.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    /// AppKit owns the layer's transform, so the image itself is turned.
    private func mirrored(_ image: CGImage) -> CGImage? {
        guard let context = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.translateBy(x: CGFloat(image.width), y: 0)
        context.scaleBy(x: -1, y: 1)
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return context.makeImage()
    }
}
