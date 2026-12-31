import AppKit
import PawmenadeCore

/// Shows the toy that is in play, if any. Only the ball can be picked up.
final class ToyController {
    var onDrag: (NSPoint) -> Void = { _ in }
    var onDrop: (CGVector) -> Void = { _ in }

    private let view = PetView(frame: .zero)
    private let panel: NSPanel
    private let frames = Dictionary(uniqueKeysWithValues: Toy.Kind.allCases.map { ($0, loadStrip("toys/\($0.rawValue)")) })

    init() {
        panel = makeOverlayPanel(showing: view)
        view.onDrag = { [weak self] in self?.onDrag($0) }
        view.onDrop = { [weak self] in self?.onDrop($0) }
    }

    func show(_ toy: Toy?) {
        guard let toy, let strip = frames[toy.kind], let image = toy.isBroken ? strip.last : strip.first else {
            if panel.isVisible { panel.orderOut(nil) }
            return
        }
        view.image = image
        view.petSize = toy.size
        panel.ignoresMouseEvents = toy.kind != .ball
        let frame = NSRect(x: (toy.x - toy.size / 2).rounded(), y: (toy.y + Configuration.dockOffset).rounded(),
                           width: toy.size, height: toy.size)
        if panel.frame != frame { panel.setFrame(frame, display: true) }
        if !panel.isVisible { panel.orderFrontRegardless() }
    }
}
