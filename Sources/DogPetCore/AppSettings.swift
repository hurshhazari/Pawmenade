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

    /// The pet shown when the app opens.
    public var defaultPet = PetProfile.misty
    public var size = Size.medium
    public var speed = Speed.normal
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
        defaultPet = defaults.stringArray(forKey: "defaultPets")?.first.flatMap(PetProfile.find) ?? defaultPet
        size = (defaults.object(forKey: "size") as? Int).flatMap(Size.init) ?? size
        speed = defaults.string(forKey: "speed").flatMap(Speed.init) ?? speed
        isMuted = defaults.object(forKey: "isMuted") as? Bool ?? isMuted
        focusMinutes = number("focusMinutes", in: Self.focusRange) ?? focusMinutes
        breakMinutes = number("breakMinutes", in: Self.breakRange) ?? breakMinutes
        dockWidthAdjustment = number("dockWidthAdjustment", in: Self.dockAdjustmentRange) ?? dockWidthAdjustment
    }

    public func save(to defaults: UserDefaults) {
        defaults.set([defaultPet.id], forKey: "defaultPets")   // a list, so that several pets can be saved later
        defaults.set(size.rawValue, forKey: "size")
        defaults.set(speed.rawValue, forKey: "speed")
        defaults.set(isMuted, forKey: "isMuted")
        defaults.set(focusMinutes, forKey: "focusMinutes")
        defaults.set(breakMinutes, forKey: "breakMinutes")
        defaults.set(dockWidthAdjustment, forKey: "dockWidthAdjustment")
    }
}
