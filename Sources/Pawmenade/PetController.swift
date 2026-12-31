import AppKit
import PawmenadeCore

/// One pet on the screen: its window, art, movement and speech.
final class PetController {
    var pet: Pet
    /// Called when the user starts the pet moving.
    var onStartMoving: () -> Void = {}
    var onClick: () -> Void = {}
    /// Called when the user touches the pet in any way.
    var onTouch: () -> Void = {}
    /// Where this pet can stand, for dragging.
    var walkways: () -> [Walkway] = { [] }

    private let panel: NSPanel
    private let view: PetView
    private var frames: [Pose: [CGImage]] = [:]
    private var accessories: [String]?
    private var phrases: [String] = []
    private var poseClock = 0.0
    private var speechEnds = Date.distantPast
    /// Whether the pet is saying a reminder, which only a click, the focus timer or time removes.
    private var isReminding = false
    private var isShown = false
    private var random = SystemRandomNumberGenerator()

    var isSpeaking: Bool { view.speech != nil }

    /// Call `apply` before showing the pet, to load its art.
    init(profile: PetProfile, x: CGFloat, size: CGFloat, menu: NSMenu) {
        pet = Pet(x: x, size: size, profile: profile)
        view = PetView(frame: .zero)
        panel = makeOverlayPanel(showing: view)

        view.menu = menu
        view.onClick = { [weak self] in self?.click() }
        view.onStroke = { [weak self] in self?.stroke() }
        view.onDrag = { [weak self] point in self?.carry(to: point) }
        view.onDrop = { [weak self] speed in self?.pet.drop(speed: speed) }
    }

    /// Changes who this is, in the same place on the Dock. Call `apply` next.
    func show(_ profile: PetProfile) {
        pet.profile = profile
        accessories = nil
        stopSpeaking()
    }

    func apply(_ style: PetStyle) {
        let size = CGFloat(style.size.rawValue)
        pet.size = size
        pet.speedMultiplier = style.speed.multiplier
        pet.restMultiplier = style.rest.multiplier
        pet.napMultiplier = style.napDelay.multiplier
        phrases = style.phraseList
        let wanted = style.accessories(of: pet.profile)
        if wanted != accessories {
            accessories = wanted
            frames = loadFrames(of: pet.profile, wearing: wanted)
        }
        view.petSize = size
        panel.setContentSize(NSSize(width: 200, height: size + PetView.speechRoom))
    }

    /// Whether macOS shows any part of the window. Also true before the pet first appears, so that it can.
    var canBeSeen: Bool { !isShown || panel.occlusionState.contains(.visible) }

    func setShown(_ shown: Bool) {
        guard shown != isShown else { return }
        isShown = shown
        if shown {
            panel.orderFrontRegardless()
        } else {
            stopSpeaking()
            panel.orderOut(nil)
        }
    }

    func update(elapsed: Double, now: Date, walkways: [Walkway], others: [Pet], canRoam: Bool,
                isPlayful: Bool, mode: Pet.Mode, idleSeconds: Double) {
        let oldPose = pet.pose
        pet.update(elapsed: elapsed, walkways: walkways, others: others, canRoam: canRoam,
                   isPlayful: isPlayful, mode: mode, idleSeconds: idleSeconds, using: &random)
        guard let ground = pet.ground(in: walkways) else { return }
        poseClock = pet.pose == oldPose ? poseClock + elapsed : 0

        let strip = frames[pet.pose] ?? []
        let frameRate: Double
        switch pet.pose {
        case .walk:        frameRate = Configuration.walkFrameRate * Double(min(pet.pace, 2))
        case .happy:       frameRate = Configuration.happyFrameRate
        case .sit, .sleep: frameRate = Configuration.restingFrameRate
        }
        if !strip.isEmpty { view.image = strip[Int((poseClock * frameRate).rounded()) % strip.count] }
        view.facingLeft = pet.facingLeft
        if view.speech != nil && now > speechEnds { stopSpeaking() }

        let origin = NSPoint(x: (pet.x - panel.frame.width / 2).rounded(),
                             y: (ground + Configuration.dockOffset + pet.height).rounded())
        if panel.frame.origin != origin { panel.setFrameOrigin(origin) }
        setShown(true)
    }

    /// Does nothing during a reminder. Call `stopSpeaking` first to replace it.
    func say(_ text: String, for seconds: Double) {
        guard !isReminding else { return }
        view.speech = text
        speechEnds = Date().addingTimeInterval(seconds)
    }

    func stopSpeaking() {
        view.speech = nil
        isReminding = false
    }

    func remind(_ text: String) {
        pet.hop()
        onStartMoving()
        say(text, for: Configuration.reminderSeconds)
        isReminding = true
    }

    /// Answers a click with a hop, or ignores it.
    func answer() {
        guard let reply = pet.profile.reply(from: phrases, using: &random) else {
            say("...", for: 2)
            return
        }
        pet.hop()
        onStartMoving()
        say(reply, for: 2)
    }

    private func click() {
        onTouch()
        if isReminding { stopSpeaking() } else { onClick() }
    }

    private func stroke() {
        guard let reply = pet.stroke() else { return }
        onTouch()
        onStartMoving()
        say(reply, for: 2)
    }

    private func carry(to point: NSPoint) {
        onTouch()
        pet.carry(to: point, walkways: walkways())
        onStartMoving()
    }
}
