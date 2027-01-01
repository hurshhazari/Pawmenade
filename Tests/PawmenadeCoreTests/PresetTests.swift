import PawmenadeCore
import XCTest

final class PresetTests: XCTestCase {
    private let leo = PetProfile.find("leo")!
    private let millie = PetProfile.find("millie")!
    private var settings = AppSettings()

    private func withDefaults(_ test: (UserDefaults) -> Void) {
        let suite = "PawmenadePresetTests"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        test(defaults)
        defaults.removePersistentDomain(forName: suite)
    }

    func testUsingAPresetBringsBackItsPetsAndTheirStyles() {
        settings[.misty].size = .small
        settings[leo].hasBow = true
        settings.savePreset(named: " Work ", of: [.misty, leo])
        let preset = settings.presets[0]
        XCTAssertEqual(preset.name, "Work")
        XCTAssertTrue(preset.matches(pets: [.misty, leo], settings: settings))

        settings[.misty].size = .large
        settings[leo].hasBow = false
        settings[millie].speed = .fast
        XCTAssertFalse(preset.matches(pets: [.misty, leo], settings: settings))
        settings.use(preset)
        XCTAssertEqual(preset.lineUp, [.misty, leo])
        XCTAssertEqual(settings[.misty].size, .small)
        XCTAssertTrue(settings[leo].hasBow)
        XCTAssertEqual(settings[millie].speed, .fast, "not in the preset")
        XCTAssertTrue(preset.matches(pets: [.misty, leo], settings: settings))
        XCTAssertFalse(preset.matches(pets: [.misty], settings: settings))
    }

    func testAPresetNeverChangesPhrases() {
        settings[.misty].phrases = "Old"
        settings.savePreset(named: "Work", of: [.misty])
        settings[.misty].phrases = "New"
        XCTAssertTrue(settings.presets[0].matches(pets: [.misty], settings: settings))
        settings.use(settings.presets[0])
        XCTAssertEqual(settings[.misty].phrases, "New")
    }

    func testTheSameNameReplacesAndAnEmptyNameDoesNothing() {
        settings.savePreset(named: "A", of: [.misty])
        settings.savePreset(named: "B", of: [leo])
        settings.savePreset(named: "A", of: [millie])
        settings.savePreset(named: " \n", of: [leo])
        XCTAssertEqual(settings.presets.map(\.name), ["A", "B"])
        XCTAssertEqual(settings.presets[0].lineUp, [millie])
        settings.deletePreset(named: "A")
        XCTAssertEqual(settings.presets.map(\.name), ["B"])
    }

    func testPresetsComeBackAndABadOneLosesNothingElse() {
        withDefaults { defaults in
            settings[.misty].sweater = .red
            settings.savePreset(named: "Winter", of: [.misty, leo])
            settings.save(to: defaults)
            XCTAssertEqual(AppSettings(from: defaults), settings)

            let json = #"[{"name": 5}, {"name": "Odd", "pets": ["rex", "leo"], "styles": {"leo": {"size": 1, "hasGlasses": true}}}, 7]"#
            defaults.set(Data(json.utf8), forKey: "presets")
            let presets = AppSettings(from: defaults).presets
            XCTAssertEqual(presets.map(\.name), ["Odd"])
            XCTAssertEqual(presets.first?.lineUp, [leo])
            settings.use(presets[0])
            XCTAssertEqual(settings[leo].glasses, .square, "saved when glasses were only on or off")
        }
    }
}
