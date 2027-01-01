import AppKit
import PawmenadeCore
import SwiftUI

/// The `State` property wrapper. In the macOS 27 SDK, `@State` means a macro that Apple's Command Line Tools
/// can't expand, so the app would only build with Xcode.
private typealias ViewState = SwiftUI.State

struct SettingsView: View {
    let store: SettingsStore

    var body: some View {
        TabView {
            PetSettings(store: store).tabItem { Text("Pets") }
            StyleSettings(store: store).tabItem { Text("Each Pet") }
            WardrobeSettings(store: store).tabItem { Text("Wardrobe") }
            ReminderSettings(store: store).tabItem { Text("Reminders") }
            GeneralSettings(store: store).tabItem { Text("General") }
        }
        .padding(20)
        .frame(width: 480)
        .fixedSize()
    }
}

private struct PetSettings: View {
    @ObservedObject var store: SettingsStore
    @ViewState private var newName = ""
    @ViewState private var selected = ""
    @ViewState private var isDeleting = false

    /// The selected preset, or the first if it was deleted.
    private var preset: Preset? {
        store.settings.presets.first { $0.name == selected } ?? store.settings.presets.first
    }
    private var nameIsTaken: Bool {
        store.settings.presets.contains { $0.name == AppSettings.presetName(from: newName) }
    }

    var body: some View {
        Form {
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(80), alignment: .leading), count: 3), alignment: .leading) {
                ForEach(PetProfile.all) { pet in
                    Toggle(pet.name, isOn: Binding(get: { store.pets.contains(pet) },
                                                   set: { _ in store.pets = pet.toggled(in: store.pets) }))
                        .disabled(!pet.canToggle(in: store.pets))
                }
            }
            .fixedSize()
            note("Choose one to three pets.")
            Button("Make Default") { store.settings.defaultPets = store.pets }
                .disabled(store.settings.defaultPets == store.pets)
            note("Pawmenade opens with \(PetProfile.names(of: store.settings.defaultPets)).")
            Toggle("Playful surprises", isOn: $store.settings.hasSurprises)
            note("Now and then, your pets race about, meet each other or get into mischief. Never during focus.")

            Divider().padding(.vertical, 6)

            HStack {
                TextField("New preset:", text: $newName).frame(width: 260)
                Button(nameIsTaken ? "Replace" : "Save") {
                    store.settings.savePreset(named: newName, of: store.pets)
                    selected = AppSettings.presetName(from: newName) ?? selected
                    newName = ""
                }
                .disabled(AppSettings.presetName(from: newName) == nil)
            }
            note("Saves the pets on screen now, with the settings and accessories of each.")
            if let preset = preset {
                HStack {
                    Picker("Presets:", selection: Binding(get: { preset.name }, set: { selected = $0 })) {
                        ForEach(store.settings.presets, id: \.name) { Text($0.name).tag($0.name) }
                    }
                    .pickerStyle(.menu)
                    .frame(width: 220)
                    Button("Use") { store.use(preset) }
                        .disabled(preset.matches(pets: store.pets, settings: store.settings))
                    Button("Delete…") { isDeleting = true }
                }
                note("Using a preset replaces the settings of its pets, but not their phrases. Presets are also in the Pets menu.")
                    .alert("Delete the preset “\(preset.name)”?", isPresented: $isDeleting) {
                        Button("Delete", role: .destructive) { store.settings.deletePreset(named: preset.name) }
                        Button("Cancel", role: .cancel) {}
                    }
            }
        }
        .padding()
    }
}

private struct StyleSettings: View {
    @ObservedObject var store: SettingsStore
    /// The pet whose style is shown.
    @ViewState private var pet: PetProfile

    init(store: SettingsStore) {
        self.store = store
        _pet = State(initialValue: store.pets[0])
    }

    var body: some View {
        Form {
            Picker("Change:", selection: $pet) {
                ForEach(PetProfile.all) { Text($0.name).tag($0) }
            }
            .pickerStyle(.menu)
            note(store.pets.contains(pet) ? "Only \(pet.name) changes." : "Show \(pet.name) to see the changes.")
            Picker("Size:", selection: $store.settings[pet].size) {
                Text("Small").tag(PetStyle.Size.small)
                Text("Medium").tag(PetStyle.Size.medium)
                Text("Large").tag(PetStyle.Size.large)
            }
            Picker("Walking speed:", selection: $store.settings[pet].speed) {
                Text("Slow").tag(PetStyle.Speed.slow)
                Text("Normal").tag(PetStyle.Speed.normal)
                Text("Fast").tag(PetStyle.Speed.fast)
            }
            Toggle("Walk between screens", isOn: $store.settings[pet].walksBetweenScreens)
            note("Works where your screens meet side by side. You can always drag a pet to another screen.")

            Divider().padding(.vertical, 6)

            durationPicker("Rests:", $store.settings[pet].rest)
            durationPicker("Nap delay:", $store.settings[pet].napDelay)
            note("How long \(pet.name) sits between walks, and how long you are away before \(pet.name) naps. Focus sessions and breaks stay the same.")
            VStack(alignment: .leading) {
                TextEditor(text: $store.settings[pet].phrases)
                    .font(.body)
                    .frame(width: 250, height: 56)
                    .border(Color.secondary.opacity(0.4))
                    .accessibilityLabel("Phrases")
                note("What \(pet.name) says when clicked, one phrase on each line, up to \(PetStyle.phraseLength) characters. Leave empty for: \(pet.phrases.joined(separator: ", "))")
            }
        }
        .pickerStyle(.segmented)
        .padding()
    }
}

private struct WardrobeSettings: View {
    @ObservedObject var store: SettingsStore
    /// The pet being dressed.
    @ViewState private var pet: PetProfile

    init(store: SettingsStore) {
        self.store = store
        _pet = State(initialValue: store.pets[0])
    }

    var body: some View {
        HStack(alignment: .top, spacing: 20) {
            VStack {
                if let picture = loadFrames(of: pet, wearing: store.settings[pet].accessories(of: pet))[.sit]?.first {
                    Image(picture, scale: 1, label: Text("\(pet.name) in these clothes"))
                        .interpolation(.none)
                        .resizable()
                        .frame(width: 144, height: 144)
                }
                Menu("Looks") {
                    ForEach(PetStyle.Look.allCases, id: \.self) { look in
                        Button(look.rawValue.capitalized) { store.settings[pet].wear(look, on: pet) }
                    }
                }
                Button("Surprise Me") {
                    var random = SystemRandomNumberGenerator()
                    store.settings[pet].wearSurprise(on: pet, using: &random)
                }
                Button("Take Everything Off") { store.settings[pet].wear(nil, on: pet) }
            }
            .frame(width: 150)
            Form {
                Picker("Dress:", selection: $pet) {
                    ForEach(PetProfile.all) { Text($0.name).tag($0) }
                }
                itemPicker("Hat:", $store.settings[pet].hat)
                itemPicker("Glasses:", $store.settings[pet].glasses)
                itemPicker("Mouth:", $store.settings[pet].mouthItem)
                itemPicker("Neck:", $store.settings[pet][collarOf: pet])
                Picker("Clothes:", selection: $store.settings[pet].sweater) {
                    Text("None").tag(PetStyle.Sweater.none)
                    Text("Red Sweater").tag(PetStyle.Sweater.red)
                    Text("Blue Sweater").tag(PetStyle.Sweater.blue)
                    Text("Green Sweater").tag(PetStyle.Sweater.green)
                    Text("Santa Suit").tag(PetStyle.Sweater.santa)
                    Text("Wizard Robe").tag(PetStyle.Sweater.robe)
                }
                Toggle("Lightning bolt", isOn: $store.settings[pet].hasBolt)
                Toggle("Bow", isOn: $store.settings[pet].hasBow)
                note("Hats cover the lightning bolt. Pets put away what they wear on the neck or hold in the mouth when they nap.")
            }
            .pickerStyle(.menu)
        }
        .padding()
    }
}

/// A menu of every item that can go in one place, named after its art.
private func itemPicker<Item: CaseIterable & Hashable & RawRepresentable>(_ title: String, _ item: Binding<Item>) -> some View
where Item.RawValue == String {
    Picker(title, selection: item) {
        ForEach(Array(Item.allCases), id: \.self) { Text($0.rawValue.capitalized).tag($0) }
    }
}

private func durationPicker(_ title: String, _ duration: Binding<PetStyle.Duration>) -> some View {
    Picker(title, selection: duration) {
        Text("Short").tag(PetStyle.Duration.short)
        Text("Normal").tag(PetStyle.Duration.normal)
        Text("Long").tag(PetStyle.Duration.long)
    }
}

private struct ReminderSettings: View {
    @ObservedObject var store: SettingsStore

    var body: some View {
        VStack(alignment: .leading) {
            ForEach($store.settings.reminders) { $reminder in
                let name = reminder.cleanText.isEmpty ? "New reminder" : reminder.cleanText
                HStack {
                    Toggle("On", isOn: $reminder.isOn)
                        .labelsHidden()
                        .accessibilityLabel("\(name), on")
                    TextField("Drink water", text: $reminder.text)
                        .textFieldStyle(.roundedBorder)
                        .accessibilityLabel("\(name), text")
                    Stepper(value: $reminder.minutes, in: Reminder.intervalRange, step: 5) {
                        Text("Every \(reminder.minutes) min").frame(width: 90, alignment: .trailing)
                    }
                    .fixedSize()
                    .accessibilityLabel("\(name), minutes between reminders")
                    .accessibilityValue("\(reminder.minutes)")
                    Button(role: .destructive) {
                        store.settings.reminders.removeAll { $0.id == reminder.id }
                    } label: {
                        Image(systemName: "trash")
                    }
                    .accessibilityLabel("Delete \(name)")
                }
            }
            Button("Add Reminder") { store.settings.reminders.append(Reminder()) }
                .disabled(store.settings.reminders.count >= Reminder.limit)
            note("Up to \(Reminder.limit) reminders, with up to \(Reminder.textLength) characters each. Click the pet to dismiss one.")
            note("Reminders wait during focus and while you're away. They appear at the break.")
        }
        .padding()
    }
}

private struct GeneralSettings: View {
    @ObservedObject var store: SettingsStore

    var body: some View {
        Form {
            Stepper("Focus: \(store.settings.focusMinutes) min",
                    value: $store.settings.focusMinutes, in: AppSettings.focusRange, step: 5)
            Stepper("Break: \(store.settings.breakMinutes) min",
                    value: $store.settings.breakMinutes, in: AppSettings.breakRange)
            note("Changes apply from the next focus session or break.")
            Toggle("Mute sounds", isOn: $store.settings.isMuted)

            Divider().padding(.vertical, 6)

            Stepper("Dock width: \(store.settings.dockWidthAdjustment, specifier: "%+d") points",
                    value: $store.settings.dockWidthAdjustment, in: AppSettings.dockAdjustmentRange, step: 10)
            note("Raise this if your pets stop short of the Dock's ends. Lower it if they walk past them.")

            Divider().padding(.vertical, 6)

            if #available(macOS 13, *) {
                LoginToggle()
            } else {
                Toggle("Open at login", isOn: .constant(false)).disabled(true)
                note("Needs macOS 13. On this Mac, add Pawmenade in System Preferences > Users & Groups > Login Items.")
            }
        }
        .padding()
    }
}

private func note(_ text: String) -> some View {
    Text(text)
        .font(.caption)
        .foregroundColor(.secondary)
        .frame(maxWidth: 250, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
}

@available(macOS 13, *)
private struct LoginToggle: View {
    @ViewState private var isEnabled = LoginItem.isEnabled
    @ViewState private var message = LoginToggle.approvalMessage

    private static var approvalMessage: String {
        LoginItem.needsApproval ? "Allow Pawmenade in System Settings > General > Login Items." : ""
    }

    var body: some View {
        Toggle("Open at login", isOn: Binding(get: { isEnabled }, set: change))
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                refresh()
            }
        if !message.isEmpty { note(message) }
    }

    private func change(to enabled: Bool) {
        do {
            try LoginItem.set(enabled)
            refresh()
        } catch {
            refresh()
            if message.isEmpty { message = "Couldn't change this: \(error.localizedDescription)" }
        }
    }

    private func refresh() {
        isEnabled = LoginItem.isEnabled
        message = Self.approvalMessage
    }
}
