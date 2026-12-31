import CoreGraphics

/// Who a pet is and how it behaves.
public struct PetProfile: Identifiable, Hashable {
    /// Also the name of the pet's folder in Resources/sprites.
    public let id: String
    public let name: String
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

    public static let misty = PetProfile(
        id: "misty", name: "Misty", walkSpeed: 90, restSeconds: 4...12, napAfterSeconds: 120,
        ignoreChance: 0, phrases: ["Woof!", "♥", "Misty is happy"])

    public static let all = [
        misty,
        PetProfile(id: "leo", name: "Leo", walkSpeed: 75, restSeconds: 6...16, napAfterSeconds: 90,
                   ignoreChance: 0, phrases: ["Woof!", "♥", "Leo is happy"]),
        PetProfile(id: "millie", name: "Millie", walkSpeed: 120, restSeconds: 2...7, napAfterSeconds: 180,
                   ignoreChance: 0, phrases: ["Yip!", "♥", "Millie wants to play"]),
        PetProfile(id: "cymbal", name: "Cymbal", walkSpeed: 80, restSeconds: 6...18, napAfterSeconds: 90,
                   ignoreChance: 0, phrases: ["Woof!", "♥", "Cymbal is a good dog"]),
        PetProfile(id: "jupiter", name: "Jupiter", walkSpeed: 100, restSeconds: 5...20, napAfterSeconds: 100,
                   ignoreChance: 1.0 / 4, phrases: ["Meow!", "Mrrp?", "♥"]),
        PetProfile(id: "neptune", name: "Neptune", walkSpeed: 65, restSeconds: 10...30, napAfterSeconds: 60,
                   ignoreChance: 1.0 / 3, phrases: ["Meow.", "Purr...", "♥"]),
    ]

    public static func find(_ id: String) -> PetProfile? { all.first { $0.id == id } }

    /// What the pet says to a click, or nil if it ignores you.
    public func reply<Random: RandomNumberGenerator>(using random: inout Random) -> String? {
        Double.random(in: 0..<1, using: &random) < ignoreChance ? nil : phrases.randomElement(using: &random)
    }
}
