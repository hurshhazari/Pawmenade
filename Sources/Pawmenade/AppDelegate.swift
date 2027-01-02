import AppKit
import PawmenadeCore
import SwiftUI

/// Runs the app: owns the pets, their games, the menu, the focus timer and the animation timer.
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSMenuItemValidation {
    private let store = SettingsStore()
    private var settings: AppSettings { store.settings }
    private var controllers: [PetController] = []
    private var play = Play()
    private let toyController = ToyController()
    private var random = SystemRandomNumberGenerator()
    /// For testing: `open Pawmenade.app --args -surprise zoomies` (or crime, or meeting).
    private var requestedSurprise = UserDefaults.standard.string(forKey: "surprise")
    private var requestedSurpriseAt = Date().addingTimeInterval(3)
    private var settingsWindow: NSWindow?
    private var statusItem: NSStatusItem!
    private let menu = NSMenu()
    private let timeLeftItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let startFocusItem = NSMenuItem(title: "Start Focus", action: #selector(startFocus), keyEquivalent: "")
    private let stopItem = NSMenuItem(title: "Stop", action: #selector(stopTimer), keyEquivalent: "")
    private let petItem = NSMenuItem(title: "Pets", action: nil, keyEquivalent: "")
    private let ballItem = NSMenuItem(title: "", action: #selector(toggleBall), keyEquivalent: "")
    private let hideItem = NSMenuItem(title: "", action: #selector(hidePet), keyEquivalent: "")
    private let showItem = NSMenuItem(title: "", action: #selector(showPet), keyEquivalent: "")
    private let updateItem = NSMenuItem(title: "Check for Updates…", action: #selector(checkForUpdates), keyEquivalent: "")
    private var isCheckingForUpdates = false
    private var presetItems: [NSMenuItem] = []
    private var timer: Timer?

    private lazy var dock = DockReader.read(widthAdjustment: settings.dockWidthAdjustment)
    private var dockReadAt = Date()
    private var hiddenDock = HiddenDock()
    /// Where each pet can stand. Empty until something asks for it after an update.
    private var grounds: [[Walkway]] = []
    private lazy var pomodoro = PomodoroTimer(focusMinutes: Double(settings.focusMinutes), breakMinutes: Double(settings.breakMinutes))

    private static let quietKey = "hiddenUntil"
    private var quiet = QuietMode(endsAt: UserDefaults.standard.object(forKey: quietKey) as? Date)

    private var lastTick = Date()
    private var idleSeconds = 0.0
    private var idleReadAt = Date.distantPast
    private var lastGreeting = ""
    private var schedule = ReminderSchedule()

    func applicationDidFinishLaunching(_ notification: Notification) {
        setUpMenu()
        setUpEditMenu()
        applySettings()
        store.onChange = { [weak self] in self?.applySettings() }

        toyController.onDrag = { [weak self] in self?.carryBall(to: $0) }
        toyController.onDrop = { [weak self] in self?.play.dropBall(speed: $0) }

        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(appsChanged), name: name, object: nil)
        }

        NotificationCenter.default.addObserver(self, selector: #selector(visibilityChanged),
                                               name: NSWindow.didChangeOcclusionStateNotification, object: nil)

        startTimer(interval: UpdateRate.moving)
    }

    // MARK: Setup

    /// The menu bar never shows this app's own menus, but text fields need them for Copy, Paste and Undo to have shortcuts.
    private func setUpEditMenu() {
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll), keyEquivalent: "a")
        NSApp.mainMenu = NSMenu()
        NSApp.mainMenu?.addItem(withTitle: "Edit", action: nil, keyEquivalent: "").submenu = edit
    }

    private func setUpMenu() {
        menu.delegate = self
        startFocusItem.target = self
        stopItem.target = self
        menu.addItem(timeLeftItem)
        menu.addItem(startFocusItem)
        menu.addItem(stopItem)
        menu.addItem(.separator())
        let treatItem = NSMenuItem(title: "Give a Treat", action: #selector(giveTreat), keyEquivalent: "")
        treatItem.target = self
        ballItem.target = self
        menu.addItem(treatItem)
        menu.addItem(ballItem)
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
        let aboutItem = NSMenuItem(title: "About Pawmenade", action: #selector(showAbout), keyEquivalent: "")
        aboutItem.target = self
        menu.addItem(aboutItem)
        updateItem.target = self
        menu.addItem(updateItem)
        menu.addItem(NSMenuItem(title: "Quit Pawmenade", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.menu = menu
    }

    // MARK: Settings

    private func applySettings() {
        grounds = []
        updateControllers()
        for controller in controllers {
            controller.apply(settings[controller.pet.profile])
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
        if store.pets != controllers.map(\.pet.profile) { play.end() }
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
        let size = self.size(of: profile)
        let offset = (CGFloat(index) - CGFloat(store.pets.count - 1) / 2) * size
        let controller = PetController(profile: profile, x: (walkways(for: index).first?.span.middle ?? 400) + offset,
                                       size: size, menu: menu)
        controller.onStartMoving = { [weak self] in self?.startTimer(interval: UpdateRate.moving) }
        controller.onClick = { [weak self, weak controller] in controller.map { self?.clicked($0) } }
        controller.onTouch = { [weak self, weak controller] in
            guard let self, let index = self.controllers.firstIndex(where: { $0 === controller }) else { return }
            self.play.interrupt(pet: index)
        }
        controller.walkways = { [weak self, weak controller] in
            guard let self, let index = self.controllers.firstIndex(where: { $0 === controller }) else { return [] }
            return self.walkways(for: index)
        }
        return controller
    }

    private func size(of pet: PetProfile) -> CGFloat { CGFloat(settings[pet].size.rawValue) }

    @objc private func choosePets(_ item: NSMenuItem) {
        guard let pets = item.representedObject as? [PetProfile] else { return }
        store.pets = pets
    }

    @objc private func usePreset(_ item: NSMenuItem) {
        guard let preset = item.representedObject as? Preset else { return }
        store.use(preset)
    }

    /// Lists the presets below the pairs in the Pets menu.
    private func updatePresetItems() {
        presetItems.forEach { petItem.submenu?.removeItem($0) }
        presetItems = settings.presets.map { preset in
            let item = NSMenuItem(title: preset.name, action: #selector(usePreset), keyEquivalent: "")
            item.target = self
            item.representedObject = preset
            item.state = preset.matches(pets: store.pets, settings: settings) ? .on : .off
            return item
        }
        if !presetItems.isEmpty { presetItems.insert(.separator(), at: 0) }
        presetItems.forEach { petItem.submenu?.addItem($0) }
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
        activate()
        settingsWindow?.makeKeyAndOrderFront(nil)
        settingsWindow?.orderFrontRegardless()   // in case macOS declines to activate the app
    }

    @objc private func showAbout() {
        activate()
        NSApp.orderFrontStandardAboutPanel(nil)
    }

    @objc private func checkForUpdates() {
        isCheckingForUpdates = true
        UpdateChecker.check { [weak self] release in
            self?.activate()
            UpdateChecker.show(release)
            self?.isCheckingForUpdates = false
        }
    }

    private func activate() {
        if #available(macOS 14, *) {
            NSApp.activate()
        } else {
            NSApp.activate(ignoringOtherApps: true)
        }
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

        updatePresetItems()

        let isQuiet = quiet.isActive(at: Date())
        ballItem.title = play.isPlayingBall ? "Put the Ball Away" : "Play Ball"
        hideItem.isHidden = isQuiet
        showItem.isHidden = !isQuiet
    }

    private var timeLeft: String { "\(pomodoro.minutesLeft(at: Date())) min left" }

    @objc private func startFocus() {
        pomodoro.startFocus(at: Date())
        controllers.forEach { $0.stopSpeaking() }   // reminders never appear during focus
        controllers.first?.say("Focus time!", for: 4)
        if settings.hasSurprises { withPets { play, pets, walkways in play.settleFriends(&pets, walkways: walkways) } }
        startTimer(interval: UpdateRate.moving)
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

    // MARK: Games

    /// Pets nap during focus sessions, and can't be seen in quiet mode.
    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        if item === updateItem { return !isCheckingForUpdates }
        guard item.action == #selector(giveTreat) || item.action == #selector(toggleBall) else { return true }
        return pomodoro.phase != .focus && !quiet.isActive(at: Date())
    }

    @objc private func giveTreat() {
        withPets { play, pets, walkways in play.giveTreat(to: pets, walkways: walkways, using: &random) }
        startTimer(interval: UpdateRate.moving)
    }

    @objc private func toggleBall() {
        if play.isPlayingBall {
            play.end()
        } else {
            withPets { play, pets, walkways in play.startBall(with: pets, walkways: walkways) }
        }
        startTimer(interval: UpdateRate.moving)
    }

    private func carryBall(to point: NSPoint) {
        withPets { play, _, walkways in play.carryBall(to: point, walkways: walkways) }
        startTimer(interval: UpdateRate.moving)
    }

    /// Lets a game read and change the pets.
    private func withPets<Result>(_ change: (inout Play, inout [Pet], [[Walkway]]) -> Result) -> Result {
        var pets = controllers.map(\.pet)
        let result = change(&play, &pets, controllers.indices.map(walkways))
        for (controller, pet) in zip(controllers, pets) { controller.pet = pet }
        return result
    }

    private func updatePlay(elapsed: Double, now: Date, idleSeconds: Double) {
        if let name = requestedSurprise, now > requestedSurpriseAt {
            if let surprise = Play.Surprise(rawValue: name) {
                if withPets({ play, pets, walkways in play.start(surprise, pets: &pets, walkways: walkways) }) { requestedSurprise = nil }
            } else {
                if name == "zoomies" { controllers.forEach { $0.pet.startZoomies() } }
                requestedSurprise = nil
            }
        }
        let lines = withPets { play, pets, walkways in
            play.update(elapsed: elapsed, now: now, pets: &pets, walkways: walkways, mode: petMode,
                        hasSurprises: settings.hasSurprises, idleSeconds: idleSeconds, using: &random)
        }
        for line in lines { controllers[line.pet].say(line.text, for: 2) }
        toyController.show(play.toy)
    }

    // MARK: The Dock

    /// The screen whose usable area is cut short at the bottom or a side is the one showing the Dock.
    /// ponytail: a hidden Dock is assumed to be on the main screen. Finding it needs the Accessibility API.
    private func dockScreen() -> NSScreen? {
        NSScreen.screens.first {
            $0.visibleFrame.minY > $0.frame.minY || $0.visibleFrame.width < $0.frame.width
        } ?? NSScreen.screens.first
    }

    private func walkways(for index: Int) -> [Walkway] {
        if grounds.isEmpty { grounds = findWalkways() }
        return grounds[index]
    }

    /// Where each pet can stand on each screen, the Dock's first: the top of the Dock, or beside a Dock on
    /// the side, one place for each pet. Other screens have no Dock, so pets use the bottom edge.
    private func findWalkways() -> [[Walkway]] {
        guard let dockScreen = dockScreen() else { return store.pets.map { _ in [] } }
        let area = dockScreen.visibleFrame
        let others = NSScreen.screens.filter { $0 != dockScreen }.map { Walkway(screen: $0.number, bottomOf: $0.frame) }
        var inset: CGFloat = 0
        return store.pets.map { pet in
            let size = self.size(of: pet)
            let span: ClosedRange<CGFloat>
            switch dock.side {
            case .bottom: span = dock.estimate.span(on: dockScreen.frame)
            case .left:   span = (area.minX + inset)...(area.minX + inset + size)
            case .right:  span = (area.maxX - inset - size)...(area.maxX - inset)
            }
            inset += size
            return [Walkway(screen: dockScreen.number, frame: dockScreen.frame, span: span, y: area.minY + hiddenDock.lift)] + others
        }
    }

    private func readDock(at now: Date) {
        dock = DockReader.read(widthAdjustment: settings.dockWidthAdjustment)
        dockReadAt = now
        grounds = []
    }

    /// The Dock shows open apps, so its width changes with them.
    @objc private func appsChanged() { readDock(at: Date()) }

    private var hasHiddenDock: Bool { dock.isHidden && dock.side == .bottom }

    private func updateDock(elapsed: Double, now: Date) {
        if now.timeIntervalSince(dockReadAt) > 60 { readDock(at: now) }
        guard let screen = dockScreen() else { return }
        hiddenDock.update(elapsed: elapsed, cursor: NSEvent.mouseLocation, screen: screen.frame,
                          dockHeight: hasHiddenDock ? dock.estimate.height : 0)
    }

    // MARK: Animation

    private func startTimer(interval: Double) {
        guard timer?.timeInterval != interval else { return }
        timer?.invalidate()
        lastTick = Date()
        let timer = Timer(timeInterval: interval, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
        timer.tolerance = interval / 10   // lets macOS wake the processor less often
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    @objc private func tick() {
        let now = Date()
        let elapsed = min(now.timeIntervalSince(lastTick), 1)
        lastTick = now
        let phaseChanged = pomodoro.update(now: now)
        let isQuiet = quiet.isActive(at: now)
        if isQuiet {
            controllers.forEach { $0.setShown(false) }
            play.end()
            toyController.show(nil)
        } else if phaseChanged {
            controllers.first?.stopSpeaking()
            controllers.first?.say(pomodoro.phase == .onBreak ? "Break time!" : "Break's over!", for: 10)
            if pomodoro.phase == .onBreak && settings.hasSurprises { controllers.forEach { $0.pet.startZoomies() } }
            if !settings.isMuted { NSSound(named: Configuration.timerSound)?.play() }
        }
        let isHidden = isQuiet || !canSeePets
        if !isHidden { movePets(elapsed: elapsed, now: now) }
        remindIfNeeded(now: now, isHidden: isHidden)
        let isMoving = hiddenDock.isSliding || play.toy?.isMoving == true
        startTimer(interval: UpdateRate.interval(isHidden: isHidden, isMoving: isMoving, pets: controllers.map(\.pet),
                                                 hasHiddenDock: hasHiddenDock, idleSeconds: idleSeconds))
    }

    /// Whether at least one pet can be seen, and isn't covered or on a display that is off.
    private var canSeePets: Bool { controllers.contains(where: \.canBeSeen) }

    /// Wakes the pets as soon as they can be seen again. `tick` notices when they can't.
    @objc private func visibilityChanged() {
        if canSeePets { startTimer(interval: UpdateRate.moving) }
    }

    private func movePets(elapsed: Double, now: Date) {
        updateDock(elapsed: elapsed, now: now)
        grounds = []
        if now.timeIntervalSince(idleReadAt) >= 1 {
            let anyInput = CGEventType(rawValue: ~0)!
            idleSeconds = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput)
            idleReadAt = now
        }
        for (index, controller) in controllers.enumerated() {
            let others = controllers.filter { $0 !== controller }.map(\.pet)
            controller.update(elapsed: elapsed, now: now, walkways: walkways(for: index), others: others,
                              canRoam: settings[controller.pet.profile].walksBetweenScreens && dock.side == .bottom,
                              isPlayful: settings.hasSurprises, mode: petMode, idleSeconds: idleSeconds)
        }
        updatePlay(elapsed: elapsed, now: now, idleSeconds: idleSeconds)
        greetIfNeeded()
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

    /// Reminders wait until the user can see them and isn't focusing. Prefers a pet that is awake.
    private func remindIfNeeded(now: Date, isHidden: Bool) {
        let speakers = controllers.filter { $0.pet.isOnGround && $0.canBeSeen }
        let speaker = speakers.first { $0.pet.pose != .sleep } ?? speakers.first
        let canShow = !isHidden && pomodoro.phase != .focus && idleSeconds < ReminderSchedule.awayAfter
            && speaker != nil && !controllers.contains(where: \.isSpeaking)
        guard let reminder = schedule.update(now: now, reminders: settings.reminders, canShow: canShow) else { return }
        speaker?.remind(reminder.cleanText)
        if !settings.isMuted { NSSound(named: Configuration.reminderSound)?.play() }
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
