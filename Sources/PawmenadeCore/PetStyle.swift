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
    public enum Collar: String, CaseIterable, Codable { case none, bell, rope }
    public enum Sweater: String, CaseIterable, Codable { case none, red, blue, green }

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
    public var hasGlasses = false
    public var hasBow = false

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
        hasGlasses = (try? values.decode(Bool.self, forKey: .hasGlasses)) ?? hasGlasses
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

    /// The names of the art for everything `pet` wears, from the bottom layer to the top.
    public func accessories(of pet: PetProfile) -> [String] {
        let collar = self[collarOf: pet]
        return [
            sweater == .none ? nil : "sweater-\(sweater.rawValue)",
            collar == .none ? nil : collar.rawValue,
            hasGlasses ? "glasses" : nil,
            hasBow ? "bow" : nil,
        ].compactMap { $0 }
    }
}
