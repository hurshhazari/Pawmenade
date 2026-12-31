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
        settings[.misty].size = .large
        settings[.misty].speed = .slow
        settings[PetProfile.all[1]].walksBetweenScreens = false
        settings.hasSurprises = false
        settings.isMuted = true
        settings.focusMinutes = 50
        settings.breakMinutes = 10
        settings.dockWidthAdjustment = -40
        settings.reminders = [Reminder(), Reminder()]
        settings.reminders[0].text = "Drink water 💧"
        settings.reminders[1].minutes = 5
        settings.reminders[1].isOn = false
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
        defaults.set(Data("woof".utf8), forKey: "reminders")
        XCTAssertEqual(AppSettings(from: defaults), AppSettings())
    }

    func testABadReminderLosesNothingElse() {
        defaults.set(Data(#"[{"text": "Stretch", "minutes": 1}, 5, {"text": 7, "minutes": 9999, "isOn": false}, {"text": "Rest", "minutes": "x"}]"#.utf8),
                     forKey: "reminders")
        let reminders = AppSettings(from: defaults).reminders
        XCTAssertEqual(reminders.map(\.text), ["Stretch", "", "Rest"])
        XCTAssertEqual(reminders.map(\.minutes), [5, 480, 60])
        XCTAssertEqual(reminders.map(\.isOn), [true, false, true])
    }

    func testOnlyTenRemindersAreRead() {
        var settings = AppSettings()
        settings.reminders = (0..<12).map { _ in Reminder() }
        settings.save(to: defaults)
        XCTAssertEqual(AppSettings(from: defaults).reminders, Array(settings.reminders.prefix(10)))
    }

    func testEachPetHasItsOwnStyle() {
        var settings = AppSettings()
        settings[.misty].size = .small
        XCTAssertEqual(settings[.misty].size, .small)
        XCTAssertTrue(PetProfile.all.dropFirst().allSatisfy { settings[$0] == PetStyle() })
    }

    func testTheOldSharedSettingsApplyToEveryPetUntilStylesAreSaved() {
        defaults.set(144, forKey: "size")
        defaults.set("fast", forKey: "speed")
        defaults.set(false, forKey: "walksBetweenScreens")
        var settings = AppSettings(from: defaults)
        for pet in PetProfile.all {
            XCTAssertEqual(settings[pet].size, .large)
            XCTAssertEqual(settings[pet].speed, .fast)
            XCTAssertFalse(settings[pet].walksBetweenScreens)
        }
        for pet in PetProfile.all { settings[pet] = PetStyle() }
        settings.save(to: defaults)
        XCTAssertEqual(AppSettings(from: defaults), settings)
    }

    func testABadStyleValueLosesNothingElse() {
        defaults.set(Data(#"{"misty": {"size": 77, "speed": "slow"}, "leo": 5, "millie": {"size": 48}}"#.utf8), forKey: "petStyles")
        let settings = AppSettings(from: defaults)
        XCTAssertEqual(settings[.misty].size, .medium)
        XCTAssertEqual(settings[.misty].speed, .slow)
        XCTAssertEqual(settings[PetProfile.find("leo")!], PetStyle())
        XCTAssertEqual(settings[PetProfile.find("millie")!].size, .small)

        defaults.set(Data("woof".utf8), forKey: "petStyles")
        XCTAssertEqual(AppSettings(from: defaults), AppSettings())
    }
}
