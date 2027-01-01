import ImageIO
import PawmenadeCore
import XCTest

final class PetProfileTests: XCTestCase {
    func testEachPetHasItsOwnID() {
        XCTAssertEqual(Set(PetProfile.all.map(\.id)).count, PetProfile.all.count)
    }

    func testEveryPetHasAllItsImages() throws {
        let sprites = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources/sprites")
        let sizes = ["walk": (192, 48), "sit": (192, 48), "happy": (192, 48), "sleep": (96, 48), "icon": (18, 18), "icon@2x": (36, 36)]
        for pet in PetProfile.all {
            for (name, size) in sizes {
                let url = sprites.appendingPathComponent("\(pet.id)/\(name).png")
                let source = try XCTUnwrap(CGImageSourceCreateWithURL(url as CFURL, nil), url.path)
                let image = try XCTUnwrap(CGImageSourceCreateImageAtIndex(source, 0, nil), url.path)
                XCTAssertEqual(image.width, size.0, url.path)
                XCTAssertEqual(image.height, size.1, url.path)
            }
        }
    }

    func testEveryPetHasEveryAccessory() throws {
        let sprites = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources/sprites")
        let items = PetStyle.Collar.allCases.filter { $0 != .none }.map(\.rawValue)
            + PetStyle.Sweater.allCases.filter { $0 != .none }.map { "sweater-\($0.rawValue)" }
            + PetStyle.Glasses.allCases.filter { $0 != .none }.map { "glasses-\($0.rawValue)" }
            + PetStyle.MouthItem.allCases.filter { $0 != .none }.map(\.rawValue)
            + PetStyle.Hat.allCases.filter { $0 != .none }.map { "hat-\($0.rawValue)" } + ["bolt", "bow"]
        let frames = Pose.allCases.map(\.frameCount).reduce(0, +)
        for pet in PetProfile.all {
            for item in items {
                let url = sprites.appendingPathComponent("\(pet.id)/wear/\(item).png")
                let source = try XCTUnwrap(CGImageSourceCreateWithURL(url as CFURL, nil), url.path)
                let image = try XCTUnwrap(CGImageSourceCreateImageAtIndex(source, 0, nil), url.path)
                XCTAssertEqual(image.width, 48 * frames, url.path)
                XCTAssertEqual(image.height, 48, url.path)
            }
        }
    }

    func testEveryToyHasItsImage() {
        let toys = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources/sprites/toys")
        for toy in Toy.Kind.allCases {
            XCTAssertNotNil(CGImageSourceCreateWithURL(toys.appendingPathComponent("\(toy.rawValue).png") as CFURL, nil), toy.rawValue)
        }
    }

    func testFriendsAreThePairs() {
        XCTAssertTrue(PetProfile.misty.isFriend(of: PetProfile.find("cymbal")!))
        XCTAssertTrue(PetProfile.find("millie")!.isFriend(of: .misty))
        XCTAssertFalse(PetProfile.misty.isFriend(of: .misty))
        XCTAssertFalse(PetProfile.find("millie")!.isFriend(of: PetProfile.find("cymbal")!))
    }

    func testOnlyCatsIgnoreClicks() {
        var random = SystemRandomNumberGenerator()
        for pet in PetProfile.all {
            let ignored = (0..<2_000).filter { _ in pet.reply(using: &random) == nil }.count
            XCTAssertEqual(Double(ignored) / 2_000, pet.ignoreChance, accuracy: 0.08, pet.name)
        }
    }

    func testSelectionHasOneToThreeDifferentKnownPets() {
        XCTAssertEqual(PetProfile.selection(from: []), [.misty])
        XCTAssertEqual(PetProfile.selection(from: ["rex"]), [.misty])
        XCTAssertEqual(PetProfile.selection(from: ["leo", "rex", "leo", "millie", "cymbal", "misty"]).map(\.id),
                       ["leo", "millie", "cymbal"])
        XCTAssertTrue(PetProfile.pairs.allSatisfy { $0.count == 2 })
    }

    func testTogglingNeverLeavesNoPetsOrTooMany() {
        var pets = [PetProfile.misty]
        pets = PetProfile.misty.toggled(in: pets)
        XCTAssertEqual(pets, [.misty])
        for pet in PetProfile.all.dropFirst() { pets = pet.toggled(in: pets) }
        XCTAssertEqual(pets.map(\.id), ["misty", "leo", "millie"])
        pets = PetProfile.misty.toggled(in: pets)
        XCTAssertEqual(PetProfile.names(of: pets), "Leo and Millie")
    }
}
