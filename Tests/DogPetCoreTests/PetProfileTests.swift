import DogPetCore
import ImageIO
import XCTest

final class PetProfileTests: XCTestCase {
    func testEachPetHasItsOwnID() {
        XCTAssertEqual(Set(PetProfile.all.map(\.id)).count, PetProfile.all.count)
    }

    func testEveryPetHasAllItsImages() throws {
        let sprites = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources/sprites")
        let sizes = ["walk": (192, 48), "sit": (192, 48), "sleep": (96, 48), "icon": (18, 18), "icon@2x": (36, 36)]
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

    func testOnlyCatsIgnoreClicks() {
        var random = SystemRandomNumberGenerator()
        for pet in PetProfile.all {
            let ignored = (0..<2_000).filter { _ in pet.reply(using: &random) == nil }.count
            XCTAssertEqual(Double(ignored) / 2_000, pet.ignoreChance, accuracy: 0.08, pet.name)
        }
    }
}
