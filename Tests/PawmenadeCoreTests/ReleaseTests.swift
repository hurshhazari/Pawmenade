import PawmenadeCore
import XCTest

final class ReleaseTests: XCTestCase {
    private func release(_ tag: String) -> Release? {
        Release(from: Data(#"{"tag_name": "\#(tag)", "draft": false}"#.utf8))
    }

    func testReadsTheVersionFromTheTag() {
        XCTAssertEqual(release("v1.2.3")?.version, "1.2.3")
    }

    func testRefusesAnythingElse() {
        for tag in ["1.2.3", "v1.2", "v1.2.3-beta", "v1.2.3/../evil", "v1.2.3\\n", ""] {
            XCTAssertNil(release(tag), tag)
        }
        XCTAssertNil(Release(from: Data(#"{"message": "Not Found"}"#.utf8)))
        XCTAssertNil(Release(from: Data("<html>".utf8)))
    }

    func testComparesNumbersNotText() {
        XCTAssertEqual(release("v1.10.0")?.isNewer(than: "1.9.0"), true)
        XCTAssertEqual(release("v2.0.0")?.isNewer(than: "1.9.9"), true)
        XCTAssertEqual(release("v1.1.0")?.isNewer(than: "1.1.0"), false)
        XCTAssertEqual(release("v1.0.0")?.isNewer(than: "1.1.0"), false)
    }
}
