import CoreGraphics
import Foundation

/// The user's choices for one pet.
public struct PetStyle: Equatable, Codable {
    /// On-screen height in points. Sprites are 48 px, so only multiples stay crisp.
    public enum Size: Int, CaseIterable, Codable { case small = 48, medium = 96, large = 144 }

    public enum Speed: String, CaseIterable, Codable {
        case slow, normal, fast

        public var multiplier: CGFloat {
            switch self {
            case .slow:   return 0.6
            case .normal: return 1
            case .fast:   return 1.6
            }
        }
    }

    /// How long something takes, compared with what is usual for the pet.
    public enum Duration: String, CaseIterable, Codable {
        case short, normal, long

        public var multiplier: Double {
            switch self {
            case .short:  return 0.5
            case .normal: return 1
            case .long:   return 2
            }
        }
    }

    /// Each accessory's raw value is part of the name of its art.
    public enum Collar: String, CaseIterable, Codable { case none, bell, rope, scarf, bandana }
    public enum Sweater: String, CaseIterable, Codable { case none, red, blue, green, santa, robe }
    public enum Glasses: String, CaseIterable, Codable { case none, square, round, sunglasses, hearts }
    public enum MouthItem: String, CaseIterable, Codable { case none, wand, rose }
    public enum Hat: String, CaseIterable, Codable { case none, santa, wizard, party, crown, flowers, headphones }

    /// Accessories that go well together.
    public enum Look: String, CaseIterable { case wizard, christmas, birthday, royal, rockStar = "rock star" }

    /// The longest phrase that fits in the speech bubble.
    public static let phraseLength = 24

    public var size = Size.medium
    public var speed = Speed.normal
    /// Whether the pet walks to other screens by itself.
    public var walksBetweenScreens = true
    /// How long the pet sits between strolls.
    public var rest = Duration.normal
    /// How long you have to be away before the pet naps.
    public var napDelay = Duration.normal
    /// What the pet says when clicked, one phrase on each line. Empty for the pet's own phrases.
    public var phrases = ""
    /// The user's choice, or nil for the collar the pet always had.
    private var chosenCollar: Collar?
    public var sweater = Sweater.none
    public var hasBolt = false
    public var glasses = Glasses.none
    public var mouthItem = MouthItem.none
    public var hat = Hat.none
    public var hasBow = false

    /// Earlier versions had one pair of glasses, on or off.
    private enum OldKeys: CodingKey { case hasGlasses }

    public init() {}

    /// Reads each value separately, so that a missing or invalid one doesn't lose the rest.
    public init(from decoder: Decoder) throws {
        guard let values = try? decoder.container(keyedBy: CodingKeys.self) else { return }
        size = (try? values.decode(Size.self, forKey: .size)) ?? size
        speed = (try? values.decode(Speed.self, forKey: .speed)) ?? speed
        walksBetweenScreens = (try? values.decode(Bool.self, forKey: .walksBetweenScreens)) ?? walksBetweenScreens
        rest = (try? values.decode(Duration.self, forKey: .rest)) ?? rest
        napDelay = (try? values.decode(Duration.self, forKey: .napDelay)) ?? napDelay
        phrases = (try? values.decode(String.self, forKey: .phrases)) ?? phrases
        chosenCollar = try? values.decode(Collar.self, forKey: .chosenCollar)
        sweater = (try? values.decode(Sweater.self, forKey: .sweater)) ?? sweater
        hasBolt = (try? values.decode(Bool.self, forKey: .hasBolt)) ?? hasBolt
        let hadGlasses = (try? decoder.container(keyedBy: OldKeys.self).decode(Bool.self, forKey: .hasGlasses)) ?? false
        glasses = (try? values.decode(Glasses.self, forKey: .glasses)) ?? (hadGlasses ? .square : glasses)
        mouthItem = (try? values.decode(MouthItem.self, forKey: .mouthItem)) ?? mouthItem
        hat = (try? values.decode(Hat.self, forKey: .hat)) ?? hat
        hasBow = (try? values.decode(Bool.self, forKey: .hasBow)) ?? hasBow
    }

    /// The phrases, tidied up. Done here rather than on saving, so as not to change the text while it is typed.
    public var phraseList: [String] {
        phrases.split(whereSeparator: \.isNewline)
            .map { String($0.trimmingCharacters(in: .whitespaces).prefix(Self.phraseLength)) }
            .filter { !$0.isEmpty }
    }

    /// The collar `pet` wears.
    public subscript(collarOf pet: PetProfile) -> Collar {
        get { chosenCollar ?? pet.ownCollar }
        set { chosenCollar = newValue == pet.ownCollar ? nil : newValue }
    }

    /// Puts on a look in place of everything `pet` wears. Without a look, only the pet's own collar stays.
    public mutating func wear(_ look: Look?, on pet: PetProfile) {
        var outfit = PetStyle()
        switch look {
        case nil: break
        case .wizard:
            outfit[collarOf: pet] = .scarf
            outfit.sweater = .robe
            outfit.hasBolt = true
            outfit.glasses = .round
            outfit.mouthItem = .wand
        case .christmas:
            outfit[collarOf: pet] = .bell
            outfit.sweater = .santa
            outfit.hat = .santa
        case .birthday:
            outfit[collarOf: pet] = .bandana
            outfit.hat = .party
        case .royal:
            outfit.glasses = .hearts
            outfit.mouthItem = .rose
            outfit.hat = .crown
        case .rockStar:
            outfit[collarOf: pet] = .bandana
            outfit.glasses = .sunglasses
            outfit.hat = .headphones
        }
        wearAccessories(of: outfit)
    }

    /// Puts on anything, or nothing, in each place.
    public mutating func wearSurprise<Random: RandomNumberGenerator>(on pet: PetProfile, using random: inout Random) {
        var outfit = PetStyle()
        outfit[collarOf: pet] = Collar.allCases.randomElement(using: &random)!
        outfit.sweater = Sweater.allCases.randomElement(using: &random)!
        outfit.hasBolt = .random(using: &random)
        outfit.glasses = Glasses.allCases.randomElement(using: &random)!
        outfit.mouthItem = MouthItem.allCases.randomElement(using: &random)!
        outfit.hat = Hat.allCases.randomElement(using: &random)!
        outfit.hasBow = .random(using: &random)
        wearAccessories(of: outfit)
    }

    private mutating func wearAccessories(of other: PetStyle) {
        chosenCollar = other.chosenCollar
        sweater = other.sweater
        hasBolt = other.hasBolt
        glasses = other.glasses
        mouthItem = other.mouthItem
        hat = other.hat
        hasBow = other.hasBow
    }

    /// The names of the art for everything `pet` wears, from the bottom layer to the top.
    public func accessories(of pet: PetProfile) -> [String] {
        let collar = self[collarOf: pet]
        return [
            sweater == .none ? nil : "sweater-\(sweater.rawValue)",
            collar == .none ? nil : collar.rawValue,
            hasBolt ? "bolt" : nil,
            glasses == .none ? nil : "glasses-\(glasses.rawValue)",
            mouthItem == .none ? nil : mouthItem.rawValue,
            hat == .none ? nil : "hat-\(hat.rawValue)",
            hasBow ? "bow" : nil,
        ].compactMap { $0 }
    }
}
