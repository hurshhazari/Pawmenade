import AppKit

/// A see-through window above the Dock, for a pet or a toy.
func makeOverlayPanel(showing view: NSView) -> NSPanel {
    let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    panel.isReleasedWhenClosed = false
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = false
    panel.hidesOnDeactivate = false
    panel.level = .statusBar                                     // above the Dock and normal windows
    // Same on every desktop, but not over full-screen apps.
    panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenNone]
    panel.contentView = view
    return panel
}
