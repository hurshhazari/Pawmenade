import CoreGraphics
import Foundation

/// The user's choices. A missing or invalid saved value becomes the default.
public struct AppSettings: Equatable {
    public static let focusRange = 5...120
    public static let breakRange = 1...60
    public static let dockAdjustmentRange = -200...200

    /// The pets shown when the app opens. One to three.
    public var defaultPets = [PetProfile.misty]
    /// The pets the user has changed, by id.
    private var styles: [String: PetStyle] = [:]
    public private(set) var presets: [Preset] = []
    public var reminders: [Reminder] = []
    /// Whether pets sometimes play by themselves.
    public var hasSurprises = true
    public var isMuted = false
    public var focusMinutes = 25
    public var breakMinutes = 5
    /// Points to add to the estimated width of the Dock.
    public var dockWidthAdjustment = 0

    public init() {}

    public subscript(pet: PetProfile) -> PetStyle {
        get { styles[pet.id] ?? PetStyle() }
        set { styles[pet.id] = newValue }
    }

    public init(from defaults: UserDefaults) {
        func number(_ key: String, in range: ClosedRange<Int>) -> Int? {
            (defaults.object(forKey: key) as? Int).flatMap { range.contains($0) ? $0 : nil }
        }
        defaultPets = PetProfile.selection(from: defaults.stringArray(forKey: "defaultPets") ?? [])
        if let data = defaults.data(forKey: "petStyles") {
            styles = (try? JSONDecoder().decode([String: PetStyle].self, from: data)) ?? styles
        } else {
            let shared = Self.sharedStyle(from: defaults)
            if shared != PetStyle() { PetProfile.all.forEach { self[$0] = shared } }
        }
        if let data = defaults.data(forKey: "presets"), let saved = try? JSONDecoder().decode([Readable<Preset>].self, from: data) {
            presets = saved.compactMap(\.value)
        }
        if let data = defaults.data(forKey: "reminders"), let saved = try? JSONDecoder().decode([Readable<Reminder>].self, from: data) {
            reminders = Array(saved.compactMap(\.value).prefix(Reminder.limit))
        }
        hasSurprises = defaults.object(forKey: "hasSurprises") as? Bool ?? hasSurprises
        isMuted = defaults.object(forKey: "isMuted") as? Bool ?? isMuted
        focusMinutes = number("focusMinutes", in: Self.focusRange) ?? focusMinutes
        breakMinutes = number("breakMinutes", in: Self.breakRange) ?? breakMinutes
        dockWidthAdjustment = number("dockWidthAdjustment", in: Self.dockAdjustmentRange) ?? dockWidthAdjustment
    }

    public func save(to defaults: UserDefaults) {
        defaults.set(defaultPets.map(\.id), forKey: "defaultPets")
        if let data = try? JSONEncoder().encode(styles) { defaults.set(data, forKey: "petStyles") }
        if let data = try? JSONEncoder().encode(presets) { defaults.set(data, forKey: "presets") }
        if let data = try? JSONEncoder().encode(reminders) { defaults.set(data, forKey: "reminders") }
        defaults.set(hasSurprises, forKey: "hasSurprises")
        defaults.set(isMuted, forKey: "isMuted")
        defaults.set(focusMinutes, forKey: "focusMinutes")
        defaults.set(breakMinutes, forKey: "breakMinutes")
        defaults.set(dockWidthAdjustment, forKey: "dockWidthAdjustment")
    }

    /// The name a preset gets when the user types `text`, or nil if there is nothing to call it.
    public static func presetName(from text: String) -> String? {
        let name = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(30))
        return name.isEmpty ? nil : name
    }

    /// Saves how `pets` are set up now, replacing the preset that has the same name.
    public mutating func savePreset(named text: String, of pets: [PetProfile]) {
        guard let name = Self.presetName(from: text) else { return }
        let preset = Preset(name: name, pets: pets, settings: self)
        if let index = presets.firstIndex(where: { $0.name == name }) {
            presets[index] = preset
        } else {
            presets.append(preset)
        }
    }

    public mutating func deletePreset(named name: String) { presets.removeAll { $0.name == name } }

    /// Sets up the preset's pets as they were saved, except for their phrases.
    public mutating func use(_ preset: Preset) {
        for pet in preset.lineUp {
            var style = preset.style(of: pet)
            style.phrases = self[pet].phrases
            self[pet] = style
        }
    }

    /// Earlier versions saved one size, speed and screen setting for all pets.
    private static func sharedStyle(from defaults: UserDefaults) -> PetStyle {
        var style = PetStyle()
        style.size = (defaults.object(forKey: "size") as? Int).flatMap(PetStyle.Size.init) ?? style.size
        style.speed = defaults.string(forKey: "speed").flatMap(PetStyle.Speed.init) ?? style.speed
        style.walksBetweenScreens = defaults.object(forKey: "walksBetweenScreens") as? Bool ?? style.walksBetweenScreens
        return style
    }
}

/// A saved value, or nil if it can't be read, so that one bad preset or reminder doesn't lose the others.
private struct Readable<Value: Decodable>: Decodable {
    let value: Value?
    init(from decoder: Decoder) { value = try? Value(from: decoder) }
}
