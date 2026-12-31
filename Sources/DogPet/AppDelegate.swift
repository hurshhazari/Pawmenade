import AppKit
import DogPetCore
import SwiftUI

/// Connects the dog to the screen: owns the window, the menu and the animation timer.
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let store = SettingsStore()
    private var settings: AppSettings { store.settings }
    private var dogSize: CGFloat { CGFloat(settings.size.rawValue) }
    private var windowSize: NSSize { NSSize(width: 200, height: dogSize + 28) }   // room for a speech bubble
    private var panel: NSPanel!
    private var view: DogView!
    private var settingsWindow: NSWindow?
    private var statusItem: NSStatusItem!
    private let timeLeftItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let startFocusItem = NSMenuItem(title: "Start Focus", action: #selector(startFocus), keyEquivalent: "")
    private let stopItem = NSMenuItem(title: "Stop", action: #selector(stopTimer), keyEquivalent: "")
    private let hideItem = NSMenuItem(title: "Hide \(Configuration.dogName) for 1 Hour", action: #selector(hideDog), keyEquivalent: "")
    private let showItem = NSMenuItem(title: "Show \(Configuration.dogName) Now", action: #selector(showDog), keyEquivalent: "")
    private var timer: Timer?
    private var frames: [Pose: [CGImage]] = [:]

    private lazy var dock = DockReader.read(widthAdjustment: settings.dockWidthAdjustment)
    private var dockReadAt = Date()
    private var hiddenDock = HiddenDock()
    private lazy var pomodoro = PomodoroTimer(focusMinutes: Double(settings.focusMinutes), breakMinutes: Double(settings.breakMinutes))
    private var random = SystemRandomNumberGenerator()

    private static let quietKey = "hiddenUntil"
    private var quiet = QuietMode(endsAt: UserDefaults.standard.object(forKey: quietKey) as? Date)
    private var isPanelShown = false

    private var dog: Dog!
    private var poseClock = 0.0
    private var lastTick = Date()
    private var speechEnds = Date.distantPast
    private var lastGreeting = ""

    func applicationDidFinishLaunching(_ notification: Notification) {
        for pose in Pose.allCases { frames[pose] = loadFrames(pose) }
        dog = Dog(x: ground()?.span.middle ?? 400,
                  size: dogSize,
                  walkSpeed: Configuration.walkSpeed,
                  napAfterSeconds: Configuration.napAfterSeconds)
        setUpPanel()
        setUpMenu()
        applySettings()
        store.onChange = { [weak self] in self?.applySettings() }

        startTimer(interval: Configuration.movingInterval)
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
        // Same dog on every desktop, but not over full-screen apps.
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenNone]

        view = DogView(frame: NSRect(origin: .zero, size: windowSize))
        view.onClick = { [weak self] in self?.pet() }
        view.onDrag = { [weak self] point in self?.carry(to: point) }
        view.onDrop = { [weak self] in self?.dog.drop() }
        panel.contentView = view
    }

    private func setUpMenu() {
        let menu = NSMenu()
        menu.delegate = self
        startFocusItem.target = self
        stopItem.target = self
        menu.addItem(timeLeftItem)
        menu.addItem(startFocusItem)
        menu.addItem(stopItem)
        menu.addItem(.separator())
        hideItem.target = self
        showItem.target = self
        menu.addItem(hideItem)
        menu.addItem(showItem)
        menu.addItem(.separator())
        let settingsItem = NSMenuItem(title: "Settings…", action: #selector(showSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)
        menu.addItem(NSMenuItem(title: "Quit \(Configuration.dogName)", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        view.menu = menu
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let icon = loadMenuBarIcon() {
            statusItem.button?.image = icon
        } else {
            statusItem.button?.title = "🐕"
        }
        statusItem.button?.setAccessibilityLabel(Configuration.dogName)
        statusItem.menu = menu
    }

    // MARK: Settings

    private func applySettings() {
        dog.size = dogSize
        dog.walkSpeed = Configuration.walkSpeed * settings.speed.multiplier
        pomodoro.focusMinutes = Double(settings.focusMinutes)
        pomodoro.breakMinutes = Double(settings.breakMinutes)
        view.dogSize = dogSize
        panel.setContentSize(windowSize)
        readDock(at: Date())
    }

    @objc private func showSettings() {
        if settingsWindow == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(store: store)))
            window.title = "DogPet Settings"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }
        if #available(macOS 14, *) {
            NSApp.activate()
        } else {
            NSApp.activate(ignoringOtherApps: true)
        }
        settingsWindow?.makeKeyAndOrderFront(nil)
        settingsWindow?.orderFrontRegardless()   // in case macOS declines to activate the app
    }

    // MARK: Quiet mode

    @objc private func hideDog() {
        quiet.start(at: Date())
        quietModeChanged()
    }

    @objc private func showDog() {
        quiet.stop()
        quietModeChanged()
    }

    private func quietModeChanged() {
        UserDefaults.standard.set(quiet.endsAt, forKey: Self.quietKey)
        tick()
    }

    private func setPanelShown(_ shown: Bool) {
        guard shown != isPanelShown else { return }
        isPanelShown = shown
        if shown {
            panel.orderFrontRegardless()
        } else {
            view.speech = nil
            panel.orderOut(nil)
        }
    }

    // MARK: Focus timer

    func menuNeedsUpdate(_ menu: NSMenu) {
        let isRunning = pomodoro.phase != .idle
        timeLeftItem.title = "\(pomodoro.phase == .focus ? "Focus" : "Break"): \(timeLeft)"
        timeLeftItem.isHidden = !isRunning
        stopItem.isHidden = !isRunning
        startFocusItem.isHidden = isRunning

        let isQuiet = quiet.isActive(at: Date())
        hideItem.isHidden = isQuiet
        showItem.isHidden = !isQuiet
    }

    private var timeLeft: String { "\(pomodoro.minutesLeft(at: Date())) min left" }

    @objc private func startFocus() {
        pomodoro.startFocus(at: Date())
        say("Focus time!", for: 4)
    }

    @objc private func stopTimer() {
        pomodoro.stop()
        view.speech = nil
    }

    private var dogMode: Dog.Mode {
        switch pomodoro.phase {
        case .idle:    return .free
        case .focus:   return .focus
        case .onBreak: return .onBreak
        }
    }

    // MARK: The Dock

    /// The screen whose usable area is cut short at the bottom or a side is the one showing the Dock.
    /// ponytail: a hidden Dock is assumed to be on the main screen. Finding it needs the Accessibility API.
    private func dockScreen() -> NSScreen? {
        NSScreen.screens.first {
            $0.visibleFrame.minY > $0.frame.minY || $0.visibleFrame.width < $0.frame.width
        } ?? NSScreen.screens.first
    }

    /// Where the dog can stand: the top of the Dock, or the corner beside a Dock on the side.
    private func ground() -> (y: CGFloat, span: ClosedRange<CGFloat>)? {
        guard let screen = dockScreen() else { return nil }
        let area = screen.visibleFrame
        switch dock.side {
        case .bottom: return (area.minY + hiddenDock.lift, dock.estimate.span(on: screen.frame))
        case .left:   return (area.minY, area.minX...(area.minX + dogSize))
        case .right:  return (area.minY, (area.maxX - dogSize)...area.maxX)
        }
    }

    private func readDock(at now: Date) {
        dock = DockReader.read(widthAdjustment: settings.dockWidthAdjustment)
        dockReadAt = now
    }

    private func updateDock(elapsed: Double, now: Date) {
        if now.timeIntervalSince(dockReadAt) > 5 { readDock(at: now) }
        guard let screen = dockScreen() else { return }
        let canOpen = dock.isHidden && dock.side == .bottom
        hiddenDock.update(elapsed: elapsed, cursor: NSEvent.mouseLocation, screen: screen.frame,
                          dockHeight: canOpen ? dock.estimate.height : 0)
    }

    // MARK: Animation

    private func startTimer(interval: Double) {
        guard timer?.timeInterval != interval else { return }
        timer?.invalidate()
        lastTick = Date()
        let timer = Timer(timeInterval: interval, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    @objc private func tick() {
        let now = Date()
        let elapsed = min(now.timeIntervalSince(lastTick), 0.5)
        lastTick = now
        poseClock += elapsed
        let phaseChanged = pomodoro.update(now: now)
        if quiet.isActive(at: now) {
            setPanelShown(false)
            startTimer(interval: Configuration.hiddenInterval)
            return
        }

        updateDock(elapsed: elapsed, now: now)
        if phaseChanged {
            say(pomodoro.phase == .onBreak ? "Break time!" : "Break's over!", for: 10)
            if !settings.isMuted { NSSound(named: Configuration.timerSound)?.play() }
        }
        guard let ground = ground() else { return }

        let oldPose = dog.pose
        let anyInput = CGEventType(rawValue: ~0)!
        dog.update(elapsed: elapsed, span: ground.span, mode: dogMode,
                   idleSeconds: CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput),
                   using: &random)
        if dog.pose != oldPose { poseClock = 0 }
        if dog.isOnGround && dog.pose != .sleep && pomodoro.phase != .focus && view.speech == nil { greetIfNeeded() }

        let strip = frames[dog.pose] ?? []
        let frameRate = dog.pose == .walk ? Configuration.walkFrameRate : Configuration.restingFrameRate
        if !strip.isEmpty { view.image = strip[Int(poseClock * frameRate) % strip.count] }
        view.facingLeft = dog.facingLeft
        if view.speech != nil && now > speechEnds { view.speech = nil }

        let origin = NSPoint(x: (dog.x - windowSize.width / 2).rounded(),
                             y: (ground.y + Configuration.dockOffset + dog.height).rounded())
        if panel.frame.origin != origin { panel.setFrameOrigin(origin) }
        setPanelShown(true)

        let isMoving = dog.isMoving || hiddenDock.isSliding
        startTimer(interval: isMoving ? Configuration.movingInterval : Configuration.restingInterval)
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
        if pomodoro.phase == .focus {
            say(timeLeft, for: 3)
            return
        }
        dog.hop()
        startTimer(interval: Configuration.movingInterval)
        say(["Woof!", "♥", "\(Configuration.dogName) is happy"].randomElement()!, for: 2)
    }

    private func carry(to point: NSPoint) {
        guard let ground = ground() else { return }
        dog.carry(to: point, ground: ground.y, span: ground.span)
        startTimer(interval: Configuration.movingInterval)
    }
}

private extension ClosedRange where Bound == CGFloat {
    var middle: CGFloat { (lowerBound + upperBound) / 2 }
}
