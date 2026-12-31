/// Pets that appear together, and how each of them was set up when the user saved it.
public struct Preset: Codable, Equatable {
    public let name: String
    private let pets: [String]
    private let styles: [String: PetStyle]

    init(name: String, pets: [PetProfile], settings: AppSettings) {
        self.name = name
        self.pets = pets.map(\.id)
        styles = Dictionary(uniqueKeysWithValues: pets.map { ($0.id, Self.style(of: $0, in: settings)) })
    }

    public var lineUp: [PetProfile] { PetProfile.selection(from: pets) }

    /// Whether these pets are on screen and set up as they were saved.
    public func matches(pets: [PetProfile], settings: AppSettings) -> Bool {
        lineUp == pets && pets.allSatisfy { style(of: $0) == Self.style(of: $0, in: settings) }
    }

    func style(of pet: PetProfile) -> PetStyle { styles[pet.id] ?? PetStyle() }

    /// Phrases are left out: they are typed by hand, so using a preset must not replace them.
    private static func style(of pet: PetProfile, in settings: AppSettings) -> PetStyle {
        var style = settings[pet]
        style.phrases = ""
        return style
    }
}
