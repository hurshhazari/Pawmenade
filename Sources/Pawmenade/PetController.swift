import AppKit
import PawmenadeCore

/// One pet on the screen: its window, art, movement and speech.
final class PetController {
    private(set) var pet: Pet
    /// Called when a click or drag starts the pet moving.
    var onStartMoving: () -> Void = {}
    var onClick: () -> Void = {}
    /// Where this pet can stand, for dragging.
    var walkways: () -> [Walkway] = { [] }

    private let panel: NSPanel
    private let view: PetView
    private var frames: [Pose: [CGImage]] = [:]
    private var poseClock = 0.0
    private var speechEnds = Date.distantPast
    private var isShown = false
    private var random = SystemRandomNumberGenerator()

    var isSpeaking: Bool { view.speech != nil }

    init(profile: PetProfile, x: CGFloat, size: CGFloat, menu: NSMenu) {
        pet = Pet(x: x, size: size, profile: profile)
        view = PetView(frame: .zero)
        panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.level = .statusBar                                     // above the Dock and normal windows
        // Same pet on every desktop, but not over full-screen apps.
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenNone]

        view.menu = menu
        view.onClick = { [weak self] in self?.onClick() }
        view.onDrag = { [weak self] point in self?.carry(to: point) }
        view.onDrop = { [weak self] in self?.pet.drop() }
        panel.contentView = view
        show(profile)
    }

    /// Changes who this is, in the same place on the Dock.
    func show(_ profile: PetProfile) {
        pet.profile = profile
        for pose in Pose.allCases { frames[pose] = loadFrames(pose, of: profile) }
        view.speech = nil
    }

    func apply(size: CGFloat, speedMultiplier: CGFloat) {
        pet.size = size
        pet.speedMultiplier = speedMultiplier
        view.petSize = size
        panel.setContentSize(NSSize(width: 200, height: size + 28))   // room for a speech bubble
    }

    func setShown(_ shown: Bool) {
        guard shown != isShown else { return }
        isShown = shown
        if shown {
            panel.orderFrontRegardless()
        } else {
            view.speech = nil
            panel.orderOut(nil)
        }
    }

    func update(elapsed: Double, now: Date, walkways: [Walkway], others: [Pet], canRoam: Bool,
                mode: Pet.Mode, idleSeconds: Double) {
        let oldPose = pet.pose
        pet.update(elapsed: elapsed, walkways: walkways, others: others, canRoam: canRoam,
                   mode: mode, idleSeconds: idleSeconds, using: &random)
        guard let ground = pet.ground(in: walkways) else { return }
        poseClock = pet.pose == oldPose ? poseClock + elapsed : 0

        let strip = frames[pet.pose] ?? []
        let frameRate = pet.pose == .walk ? Configuration.walkFrameRate : Configuration.restingFrameRate
        if !strip.isEmpty { view.image = strip[Int(poseClock * frameRate) % strip.count] }
        view.facingLeft = pet.facingLeft
        if view.speech != nil && now > speechEnds { view.speech = nil }

        let origin = NSPoint(x: (pet.x - panel.frame.width / 2).rounded(),
                             y: (ground + Configuration.dockOffset + pet.height).rounded())
        if panel.frame.origin != origin { panel.setFrameOrigin(origin) }
        setShown(true)
    }

    func say(_ text: String, for seconds: Double) {
        view.speech = text
        speechEnds = Date().addingTimeInterval(seconds)
    }

    func stopSpeaking() { view.speech = nil }

    /// Answers a click with a hop, or ignores it.
    func answer() {
        guard let reply = pet.profile.reply(using: &random) else {
            say("...", for: 2)
            return
        }
        pet.hop()
        onStartMoving()
        say(reply, for: 2)
    }

    private func carry(to point: NSPoint) {
        pet.carry(to: point, walkways: walkways())
        onStartMoving()
    }
}
