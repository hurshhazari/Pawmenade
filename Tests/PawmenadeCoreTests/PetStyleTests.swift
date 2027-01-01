import PawmenadeCore
import XCTest

final class PetStyleTests: XCTestCase {
    private let leo = PetProfile.find("leo")!
    private let cymbal = PetProfile.find("cymbal")!

    private func decode(_ json: String) throws -> PetStyle { try JSONDecoder().decode(PetStyle.self, from: Data(json.utf8)) }

    func testEverythingComesBackAfterSaving() throws {
        var style = PetStyle()
        style.size = .large
        style.speed = .slow
        style.walksBetweenScreens = false
        style.rest = .long
        style.napDelay = .short
        style.phrases = "Hello\nBork"
        style[collarOf: leo] = .rope
        style.sweater = .green
        style.hasBolt = true
        style.glasses = .round
        style.mouthItem = .wand
        style.hat = .santa
        style.hasBow = true
        XCTAssertEqual(try JSONDecoder().decode(PetStyle.self, from: JSONEncoder().encode(style)), style)
    }

    func testAStyleSavedBeforeAccessoriesKeepsThePetsOwnCollar() throws {
        let style = try decode(#"{"size": 144, "speed": "fast", "walksBetweenScreens": true}"#)
        XCTAssertEqual(style.size, .large)
        XCTAssertEqual(style.accessories(of: .misty), ["bell"])
        XCTAssertEqual(style.accessories(of: cymbal), ["rope"])
        XCTAssertEqual(style.accessories(of: leo), [])
        XCTAssertEqual(style.rest, .normal)
    }

    func testTheOldGlassesBecomeSquareOnes() throws {
        XCTAssertEqual(try decode(#"{"hasGlasses": true}"#).glasses, .square)
        XCTAssertEqual(try decode(#"{"hasGlasses": false}"#).glasses, .none)
        XCTAssertEqual(try decode(#"{"hasGlasses": true, "glasses": "none"}"#).glasses, .none)
    }

    func testABadAccessoryLosesNothingElse() throws {
        let style = try decode(#"{"hat": "sombrero", "mouthItem": 5, "glasses": "hearts", "hasBolt": true, "sweater": "robe"}"#)
        XCTAssertEqual(style.accessories(of: leo), ["sweater-robe", "bolt", "glasses-hearts"])
    }

    func testALookChangesOnlyAccessories() {
        var style = PetStyle()
        style.size = .large
        style.speed = .slow
        style.walksBetweenScreens = false
        style.rest = .long
        style.napDelay = .short
        style.phrases = "Hi"
        let plain = style
        for look in PetStyle.Look.allCases {
            style.wear(look, on: leo)
            XCTAssertNotEqual(style, plain)
            style.wear(nil, on: leo)
            XCTAssertEqual(style, plain, look.rawValue)
        }
        var random = SystemRandomNumberGenerator()
        for _ in 0..<50 {
            style.wearSurprise(on: leo, using: &random)
            style.wear(nil, on: leo)
            XCTAssertEqual(style, plain)
        }
    }

    func testTakingEverythingOffLeavesThePetsOwnCollar() {
        var style = PetStyle()
        style.wear(.wizard, on: .misty)
        XCTAssertEqual(style.accessories(of: .misty), ["sweater-robe", "scarf", "bolt", "glasses-round", "wand"])
        style.wear(nil, on: .misty)
        XCTAssertEqual(style.accessories(of: .misty), ["bell"])
        XCTAssertEqual(style.accessories(of: leo), [])
    }

    func testTakingACollarOffIsRemembered() throws {
        var style = PetStyle()
        style[collarOf: .misty] = .none
        let saved = try JSONDecoder().decode(PetStyle.self, from: JSONEncoder().encode(style))
        XCTAssertEqual(saved[collarOf: .misty], .none)
        style[collarOf: .misty] = .bell
        XCTAssertEqual(style, PetStyle(), "putting it back is no change")
    }

    func testAccessoriesAreInDrawingOrder() {
        var style = PetStyle()
        style.hasBow = true
        style.hat = .wizard
        style.mouthItem = .rose
        style.glasses = .square
        style.hasBolt = true
        style.sweater = .blue
        XCTAssertEqual(style.accessories(of: .misty),
                       ["sweater-blue", "bell", "bolt", "glasses-square", "rose", "hat-wizard", "bow"])
    }

    func testPhrasesAreTidiedUp() {
        var style = PetStyle()
        XCTAssertEqual(style.phraseList, [])
        style.phrases = "  Hello \n\n   \r\nThis is far too long for a speech bubble\n♥"
        XCTAssertEqual(style.phraseList, ["Hello", "This is far too long for", "♥"])
    }

    func testChosenPhrasesReplaceThePetsOwn() {
        var random = SystemRandomNumberGenerator()
        for _ in 0..<50 {
            XCTAssertEqual(PetProfile.misty.reply(from: ["Hi"], using: &random), "Hi")
            XCTAssertTrue(PetProfile.misty.phrases.contains(PetProfile.misty.reply(using: &random)!))
        }
        let neptune = PetProfile.find("neptune")!
        XCTAssertTrue((0..<200).contains { _ in neptune.reply(from: ["Hi"], using: &random) == nil }, "cats still ignore you")
    }
}
