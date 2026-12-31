import CoreGraphics
import Foundation

/// The user's choices. A missing or invalid saved value becomes the default.
public struct AppSettings: Equatable {
    /// On-screen height in points. Sprites are 48 px, so only multiples stay crisp.
    public enum Size: Int, CaseIterable { case small = 48, medium = 96, large = 144 }

    public enum Speed: String, CaseIterable {
        case slow, normal, fast

        public var multiplier: CGFloat {
            switch self {
            case .slow:   return 0.6
            case .normal: return 1
            case .fast:   return 1.6
            }
        }
    }

    public static let focusRange = 5...120
    public static let breakRange = 1...60
    public static let dockAdjustmentRange = -200...200

    /// The pets shown when the app opens. One to three.
    public var defaultPets = [PetProfile.misty]
    public var size = Size.medium
    public var speed = Speed.normal
    /// Whether pets walk to other screens by themselves.
    public var walksBetweenScreens = true
    /// Whether pets sometimes play by themselves.
    public var hasSurprises = true
    public var isMuted = false
    public var focusMinutes = 25
    public var breakMinutes = 5
    /// Points to add to the estimated width of the Dock.
    public var dockWidthAdjustment = 0

    public init() {}

    public init(from defaults: UserDefaults) {
        func number(_ key: String, in range: ClosedRange<Int>) -> Int? {
            (defaults.object(forKey: key) as? Int).flatMap { range.contains($0) ? $0 : nil }
        }
        defaultPets = PetProfile.selection(from: defaults.stringArray(forKey: "defaultPets") ?? [])
        size = (defaults.object(forKey: "size") as? Int).flatMap(Size.init) ?? size
        speed = defaults.string(forKey: "speed").flatMap(Speed.init) ?? speed
        walksBetweenScreens = defaults.object(forKey: "walksBetweenScreens") as? Bool ?? walksBetweenScreens
        hasSurprises = defaults.object(forKey: "hasSurprises") as? Bool ?? hasSurprises
        isMuted = defaults.object(forKey: "isMuted") as? Bool ?? isMuted
        focusMinutes = number("focusMinutes", in: Self.focusRange) ?? focusMinutes
        breakMinutes = number("breakMinutes", in: Self.breakRange) ?? breakMinutes
        dockWidthAdjustment = number("dockWidthAdjustment", in: Self.dockAdjustmentRange) ?? dockWidthAdjustment
    }

    public func save(to defaults: UserDefaults) {
        defaults.set(defaultPets.map(\.id), forKey: "defaultPets")
        defaults.set(size.rawValue, forKey: "size")
        defaults.set(speed.rawValue, forKey: "speed")
        defaults.set(walksBetweenScreens, forKey: "walksBetweenScreens")
        defaults.set(hasSurprises, forKey: "hasSurprises")
        defaults.set(isMuted, forKey: "isMuted")
        defaults.set(focusMinutes, forKey: "focusMinutes")
        defaults.set(breakMinutes, forKey: "breakMinutes")
        defaults.set(dockWidthAdjustment, forKey: "dockWidthAdjustment")
    }
}
