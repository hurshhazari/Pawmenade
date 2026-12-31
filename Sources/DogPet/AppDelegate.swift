import AppKit
import DogPetCore

/// Connects the dog to the screen: owns the window, the menu and the animation timer.
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let windowSize = NSSize(width: 200, height: Configuration.dogSize + 28)
    private var panel: NSPanel!
    private var view: DogView!
    private var statusItem: NSStatusItem!
    private var timer: Timer?
    private var frames: [Pose: [CGImage]] = [:]

    private var dog: Dog!
    private var poseClock = 0.0
    private var lastTick = Date()
    private var speechEnds = Date.distantPast
    private var lastGreeting = ""

    func applicationDidFinishLaunching(_ notification: Notification) {
        for pose in Pose.allCases { frames[pose] = loadFrames(pose) }
        dog = Dog(x: dockScreen()?.frame.midX ?? 400,
                  size: Configuration.dogSize,
                  walkSpeed: Configuration.walkSpeed,
                  napAfterSeconds: Configuration.napAfterSeconds)
        setUpPanel()
        setUpMenu()
        panel.orderFrontRegardless()

        let timer = Timer(timeInterval: 1.0 / 30.0, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    // MARK: Setup

    private func setUpPanel() {
        panel = NSPanel(contentRect: NSRect(origin: .zero, size: windowSize),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.level = .statusBar                                     // above the Dock and normal windows
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary]  // same dog on every desktop

        view = DogView(frame: NSRect(origin: .zero, size: windowSize))
        view.onClick = { [weak self] in self?.pet() }
        view.onDrag = { [weak self] point in self?.carry(to: point) }
        view.onDrop = { [weak self] in self?.dog.drop() }
        panel.contentView = view
    }

    private func setUpMenu() {
        let menu = NSMenu()
        let follow = NSMenuItem(title: "Follow my cursor", action: #selector(toggleFollow(_:)), keyEquivalent: "")
        follow.target = self
        follow.state = .on
        menu.addItem(follow)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit \(Configuration.dogName)", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        view.menu = menu
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.title = "🐕"
        statusItem.menu = menu
    }

    // MARK: Animation

    /// The screen whose usable area starts above its bottom edge is the one showing the Dock.
    private func dockScreen() -> NSScreen? {
        NSScreen.screens.first { $0.visibleFrame.minY > $0.frame.minY } ?? NSScreen.screens.first
    }

    @objc private func tick() {
        guard let area = dockScreen()?.visibleFrame else { return }
        let now = Date()
        let elapsed = min(now.timeIntervalSince(lastTick), 0.1)
        lastTick = now
        poseClock += elapsed

        let oldPose = dog.pose
        let anyInput = CGEventType(rawValue: ~0)!
        dog.update(elapsed: elapsed, area: area, cursorX: NSEvent.mouseLocation.x,
                   idleSeconds: CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput))
        if dog.pose != oldPose { poseClock = 0 }
        if dog.isOnGround && dog.pose != .sleep { greetIfNeeded() }

        let strip = frames[dog.pose] ?? []
        let frameRate = dog.pose == .walk ? Configuration.walkFrameRate : Configuration.restingFrameRate
        if !strip.isEmpty { view.image = strip[Int(poseClock * frameRate) % strip.count] }
        view.facingLeft = dog.facingLeft
        if view.speech != nil && now > speechEnds { view.speech = nil }
        view.needsDisplay = true

        let ground = area.minY + Configuration.dockOffset
        panel.setFrameOrigin(NSPoint(x: (dog.x - windowSize.width / 2).rounded(), y: (ground + dog.height).rounded()))
    }

    // MARK: Speech

    private func greetIfNeeded() {
        let text = greeting(forHour: Calendar.current.component(.hour, from: Date()))
        guard text != lastGreeting else { return }
        lastGreeting = text
        say(text, for: 6)
    }

    private func say(_ text: String, for seconds: Double) {
        view.speech = text
        speechEnds = Date().addingTimeInterval(seconds)
    }

    // MARK: Mouse and menu actions

    private func pet() {
        dog.hop()
        say(["Woof!", "♥", "\(Configuration.dogName) is happy"].randomElement()!, for: 2)
    }

    private func carry(to point: NSPoint) {
        guard let area = dockScreen()?.visibleFrame else { return }
        dog.carry(to: point, in: area)
    }

    @objc private func toggleFollow(_ item: NSMenuItem) {
        dog.followsCursor.toggle()
        item.state = dog.followsCursor ? .on : .off
    }
}
