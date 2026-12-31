import AppKit
import PawmenadeCore
import SwiftUI

/// Runs the app: owns the pets, the menu, the focus timer and the animation timer.
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let store = SettingsStore()
    private var settings: AppSettings { store.settings }
    private var petSize: CGFloat { CGFloat(settings.size.rawValue) }
    private var controllers: [PetController] = []
    private var settingsWindow: NSWindow?
    private var statusItem: NSStatusItem!
    private let menu = NSMenu()
    private let timeLeftItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let startFocusItem = NSMenuItem(title: "Start Focus", action: #selector(startFocus), keyEquivalent: "")
    private let stopItem = NSMenuItem(title: "Stop", action: #selector(stopTimer), keyEquivalent: "")
    private let petItem = NSMenuItem(title: "Pets", action: nil, keyEquivalent: "")
    private let hideItem = NSMenuItem(title: "", action: #selector(hidePet), keyEquivalent: "")
    private let showItem = NSMenuItem(title: "", action: #selector(showPet), keyEquivalent: "")
    private var timer: Timer?

    private lazy var dock = DockReader.read(widthAdjustment: settings.dockWidthAdjustment)
    private var dockReadAt = Date()
    private var hiddenDock = HiddenDock()
    private lazy var pomodoro = PomodoroTimer(focusMinutes: Double(settings.focusMinutes), breakMinutes: Double(settings.breakMinutes))

    private static let quietKey = "hiddenUntil"
    private var quiet = QuietMode(endsAt: UserDefaults.standard.object(forKey: quietKey) as? Date)

    private var lastTick = Date()
    private var lastGreeting = ""

    func applicationDidFinishLaunching(_ notification: Notification) {
        setUpMenu()
        applySettings()
        store.onChange = { [weak self] in self?.applySettings() }

        startTimer(interval: Configuration.movingInterval)
    }

    // MARK: Setup

    private func setUpMenu() {
        menu.delegate = self
        startFocusItem.target = self
        stopItem.target = self
        menu.addItem(timeLeftItem)
        menu.addItem(startFocusItem)
        menu.addItem(stopItem)
        menu.addItem(.separator())
        hideItem.target = self
        showItem.target = self
        petItem.submenu = NSMenu()
        for pets in PetProfile.all.map({ [$0] }) + PetProfile.pairs {
            if pets == PetProfile.pairs.first { petItem.submenu?.addItem(.separator()) }
            let item = NSMenuItem(title: PetProfile.names(of: pets), action: #selector(choosePets), keyEquivalent: "")
            item.target = self
            item.representedObject = pets
            petItem.submenu?.addItem(item)
        }
        menu.addItem(petItem)
        menu.addItem(hideItem)
        menu.addItem(showItem)
        menu.addItem(.separator())
        let settingsItem = NSMenuItem(title: "Settings…", action: #selector(showSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)
        menu.addItem(NSMenuItem(title: "Quit Pawmenade", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.menu = menu
    }

    // MARK: Settings

    private func applySettings() {
        updateControllers()
        for controller in controllers {
            controller.apply(size: petSize, speedMultiplier: settings.speed.multiplier)
        }
        pomodoro.focusMinutes = Double(settings.focusMinutes)
        pomodoro.breakMinutes = Double(settings.breakMinutes)
        readDock(at: Date())

        let icon = loadMenuBarIcon(of: store.pets[0])
        let names = PetProfile.names(of: store.pets)
        statusItem.button?.image = icon
        statusItem.button?.title = icon == nil ? "🐕" : ""
        statusItem.button?.setAccessibilityLabel(names)
        hideItem.title = "Hide \(names) for 1 Hour"
        showItem.title = "Show \(names) Now"
    }

    /// Keeps the pets that stay, and lets new ones take the places of those that leave.
    private func updateControllers() {
        var leaving = controllers.filter { !store.pets.contains($0.pet.profile) }
        controllers = store.pets.enumerated().map { index, profile in
            if let staying = controllers.first(where: { $0.pet.profile == profile }) { return staying }
            guard leaving.isEmpty else {
                let replaced = leaving.removeFirst()
                replaced.show(profile)
                return replaced
            }
            return makeController(for: profile, index: index)
        }
        leaving.forEach { $0.setShown(false) }
    }

    private func makeController(for profile: PetProfile, index: Int) -> PetController {
        let offset = (CGFloat(index) - CGFloat(store.pets.count - 1) / 2) * petSize
        let controller = PetController(profile: profile, x: (walkways(for: index).first?.span.middle ?? 400) + offset,
                                       size: petSize, menu: menu)
        controller.onStartMoving = { [weak self] in self?.startTimer(interval: Configuration.movingInterval) }
        controller.onClick = { [weak self, weak controller] in controller.map { self?.clicked($0) } }
        controller.walkways = { [weak self, weak controller] in
            guard let self, let index = self.controllers.firstIndex(where: { $0 === controller }) else { return [] }
            return self.walkways(for: index)
        }
        return controller
    }

    @objc private func choosePets(_ item: NSMenuItem) {
        guard let pets = item.representedObject as? [PetProfile] else { return }
        store.pets = pets
    }

    @objc private func showSettings() {
        if settingsWindow == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(store: store)))
            window.title = "Pawmenade Settings"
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

    @objc private func hidePet() {
        quiet.start(at: Date())
        quietModeChanged()
    }

    @objc private func showPet() {
        quiet.stop()
        quietModeChanged()
    }

    private func quietModeChanged() {
        UserDefaults.standard.set(quiet.endsAt, forKey: Self.quietKey)
        tick()
    }

    // MARK: Focus timer

    func menuNeedsUpdate(_ menu: NSMenu) {
        let isRunning = pomodoro.phase != .idle
        timeLeftItem.title = "\(pomodoro.phase == .focus ? "Focus" : "Break"): \(timeLeft)"
        timeLeftItem.isHidden = !isRunning
        stopItem.isHidden = !isRunning
        startFocusItem.isHidden = isRunning

        for item in petItem.submenu?.items ?? [] {
            let pets = item.representedObject as? [PetProfile] ?? []
            item.state = Set(pets) == Set(store.pets) ? .on : .off
        }

        let isQuiet = quiet.isActive(at: Date())
        hideItem.isHidden = isQuiet
        showItem.isHidden = !isQuiet
    }

    private var timeLeft: String { "\(pomodoro.minutesLeft(at: Date())) min left" }

    @objc private func startFocus() {
        pomodoro.startFocus(at: Date())
        controllers.first?.say("Focus time!", for: 4)
    }

    @objc private func stopTimer() {
        pomodoro.stop()
        controllers.forEach { $0.stopSpeaking() }
    }

    private var petMode: Pet.Mode {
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

    /// Where a pet can stand on each screen, the Dock's first: the top of the Dock, or beside a Dock on
    /// the side, one place for each pet. Other screens have no Dock, so pets use the bottom edge.
    private func walkways(for index: Int) -> [Walkway] {
        guard let dockScreen = dockScreen() else { return [] }
        let area = dockScreen.visibleFrame
        let inset = CGFloat(index) * petSize
        let span: ClosedRange<CGFloat>
        switch dock.side {
        case .bottom: span = dock.estimate.span(on: dockScreen.frame)
        case .left:   span = (area.minX + inset)...(area.minX + inset + petSize)
        case .right:  span = (area.maxX - inset - petSize)...(area.maxX - inset)
        }
        let home = Walkway(screen: dockScreen.number, frame: dockScreen.frame, span: span, y: area.minY + hiddenDock.lift)
        return [home] + NSScreen.screens.filter { $0 != dockScreen }.map { Walkway(screen: $0.number, bottomOf: $0.frame) }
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
        let phaseChanged = pomodoro.update(now: now)
        if quiet.isActive(at: now) {
            controllers.forEach { $0.setShown(false) }
            startTimer(interval: Configuration.hiddenInterval)
            return
        }

        updateDock(elapsed: elapsed, now: now)
        if phaseChanged {
            controllers.first?.say(pomodoro.phase == .onBreak ? "Break time!" : "Break's over!", for: 10)
            if !settings.isMuted { NSSound(named: Configuration.timerSound)?.play() }
        }
        let anyInput = CGEventType(rawValue: ~0)!
        let idleSeconds = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput)
        for (index, controller) in controllers.enumerated() {
            let others = controllers.filter { $0 !== controller }.map(\.pet)
            controller.update(elapsed: elapsed, now: now, walkways: walkways(for: index), others: others,
                              canRoam: settings.walksBetweenScreens && dock.side == .bottom, mode: petMode, idleSeconds: idleSeconds)
        }
        greetIfNeeded()

        let isMoving = hiddenDock.isSliding || controllers.contains { $0.pet.isMoving }
        startTimer(interval: isMoving ? Configuration.movingInterval : Configuration.restingInterval)
    }

    // MARK: Speech

    /// Only one pet speaks for all of them.
    private func greetIfNeeded() {
        guard pomodoro.phase != .focus, !controllers.contains(where: \.isSpeaking),
              let speaker = controllers.first(where: { $0.pet.isOnGround && $0.pet.pose != .sleep }) else { return }
        let text = greeting(forHour: Calendar.current.component(.hour, from: Date()))
        guard text != lastGreeting else { return }
        lastGreeting = text
        speaker.say(text, for: 6)
    }

    // MARK: Clicks

    private func clicked(_ controller: PetController) {
        if pomodoro.phase == .focus {
            controller.say(timeLeft, for: 3)
        } else {
            controller.answer()
        }
    }
}

private extension ClosedRange where Bound == CGFloat {
    var middle: CGFloat { (lowerBound + upperBound) / 2 }
}

private extension NSScreen {
    var number: CGDirectDisplayID {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }
}
