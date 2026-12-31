import CoreGraphics
import Foundation

/// Who a pet is and how it behaves.
public struct PetProfile: Identifiable, Hashable {
    public enum Species { case dog, cat }

    /// Also the name of the pet's folder in Resources/sprites.
    public let id: String
    public let name: String
    public let species: Species
    /// Points per second at normal speed.
    public let walkSpeed: CGFloat
    /// How long the pet sits between strolls.
    public let restSeconds: ClosedRange<Double>
    /// The pet sleeps when you haven't touched the Mac for this long.
    public let napAfterSeconds: Double
    /// How often the pet can't be bothered with a click, from 0 to 1.
    public let ignoreChance: Double
    /// What the pet says when clicked.
    public let phrases: [String]
    /// How many strokes the pet accepts before it has had enough, or nil if it never tires of them.
    public var strokeLimit: Int?
    /// How often the end of a rest leads to a mad dash, from 0 to 1.
    public var zoomiesChance = 1.0 / 40
    /// How often the pet turns down a treat, from 0 to 1.
    public var treatRefusalChance = 0.0
    /// The collar the pet wears unless the user chooses another.
    public var ownCollar = PetStyle.Collar.none

    public static let misty = PetProfile(
        id: "misty", name: "Misty", species: .dog, walkSpeed: 90, restSeconds: 4...12, napAfterSeconds: 120,
        ignoreChance: 0, phrases: ["Woof!", "♥", "Misty is happy"], ownCollar: .bell)

    public static let all = [
        misty,
        PetProfile(id: "leo", name: "Leo", species: .dog, walkSpeed: 75, restSeconds: 6...16, napAfterSeconds: 90,
                   ignoreChance: 0, phrases: ["Woof!", "♥", "Leo is happy"]),
        PetProfile(id: "millie", name: "Millie", species: .dog, walkSpeed: 120, restSeconds: 2...7, napAfterSeconds: 180,
                   ignoreChance: 0, phrases: ["Yip!", "♥", "Millie wants to play"], zoomiesChance: 1.0 / 15),
        PetProfile(id: "cymbal", name: "Cymbal", species: .dog, walkSpeed: 80, restSeconds: 6...18, napAfterSeconds: 90,
                   ignoreChance: 0, phrases: ["Woof!", "♥", "Cymbal is a good dog"], ownCollar: .rope),
        PetProfile(id: "jupiter", name: "Jupiter", species: .cat, walkSpeed: 100, restSeconds: 5...20, napAfterSeconds: 100,
                   ignoreChance: 1.0 / 4, phrases: ["Meow!", "Mrrp?", "♥"], strokeLimit: 6),
        PetProfile(id: "neptune", name: "Neptune", species: .cat, walkSpeed: 65, restSeconds: 10...30, napAfterSeconds: 60,
                   ignoreChance: 1.0 / 3, phrases: ["Meow.", "Purr...", "♥"], strokeLimit: 3,
                   zoomiesChance: 1.0 / 80, treatRefusalChance: 1.0 / 2),
    ]

    public static func find(_ id: String) -> PetProfile? { all.first { $0.id == id } }

    /// Pets that go well together, offered in the menu.
    public static let pairs = [["misty", "cymbal"], ["misty", "millie"], ["neptune", "jupiter"]].map(selection)

    /// Whether this pet and `other` are one of the pairs.
    public func isFriend(of other: PetProfile) -> Bool {
        self != other && Self.pairs.contains { $0.contains(self) && $0.contains(other) }
    }

    /// The most pets that can be on the Dock at once.
    public static let maximumTogether = 3

    /// Turns saved ids into one to three different pets. Falls back to Misty.
    public static func selection(from ids: [String]) -> [PetProfile] {
        var pets: [PetProfile] = []
        for pet in ids.compactMap(find) where !pets.contains(pet) { pets.append(pet) }
        return pets.isEmpty ? [misty] : Array(pets.prefix(maximumTogether))
    }

    /// Whether the pet can be added to or taken out of `pets`, leaving one to three.
    public func canToggle(in pets: [PetProfile]) -> Bool {
        pets.contains(self) ? pets.count > 1 : pets.count < Self.maximumTogether
    }

    /// Adds the pet to `pets`, or takes it out if it is already there.
    public func toggled(in pets: [PetProfile]) -> [PetProfile] {
        guard canToggle(in: pets) else { return pets }
        return pets.contains(self) ? pets.filter { $0 != self } : pets + [self]
    }

    /// For example "Misty, Leo and Millie".
    public static func names(of pets: [PetProfile]) -> String {
        let formatter = ListFormatter()
        formatter.locale = Locale(identifier: "en_GB")   // the app's text is in English
        return formatter.string(from: pets.map(\.name)) ?? ""
    }

    /// What the pet says to a click, or nil if it ignores you. The user's phrases replace the pet's own.
    public func reply<Random: RandomNumberGenerator>(from chosen: [String] = [], using random: inout Random) -> String? {
        Double.random(in: 0..<1, using: &random) < ignoreChance ? nil : (chosen.isEmpty ? phrases : chosen).randomElement(using: &random)
    }
}
