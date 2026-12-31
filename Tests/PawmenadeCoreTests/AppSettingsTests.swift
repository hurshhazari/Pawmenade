import PawmenadeCore
import XCTest

final class AppSettingsTests: XCTestCase {
    private let suite = "PawmenadeSettingsTests"
    private var defaults: UserDefaults!

    override func setUp() {
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
    }

    override func tearDown() { defaults.removePersistentDomain(forName: suite) }

    func testNothingSavedGivesTheDefaults() {
        XCTAssertEqual(AppSettings(from: defaults), AppSettings())
    }

    func testSavedSettingsComeBack() {
        var settings = AppSettings()
        settings.defaultPets = PetProfile.pairs[2]
        settings.size = .large
        settings.speed = .slow
        settings.walksBetweenScreens = false
        settings.hasSurprises = false
        settings.isMuted = true
        settings.focusMinutes = 50
        settings.breakMinutes = 10
        settings.dockWidthAdjustment = -40
        settings.save(to: defaults)
        XCTAssertEqual(AppSettings(from: defaults), settings)
    }

    func testInvalidValuesGiveTheDefaults() {
        defaults.set(["rex"], forKey: "defaultPets")
        defaults.set(77, forKey: "size")
        defaults.set("warp", forKey: "speed")
        defaults.set("maybe", forKey: "walksBetweenScreens")
        defaults.set("maybe", forKey: "hasSurprises")
        defaults.set("maybe", forKey: "isMuted")
        defaults.set(0, forKey: "focusMinutes")
        defaults.set("ten", forKey: "breakMinutes")
        defaults.set(99_999, forKey: "dockWidthAdjustment")
        XCTAssertEqual(AppSettings(from: defaults), AppSettings())
    }
}
