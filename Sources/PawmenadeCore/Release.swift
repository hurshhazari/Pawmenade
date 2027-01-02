import Foundation

/// A published version of the app, read from GitHub's answer about the latest release.
public struct Release: Equatable {
    /// Three numbers, such as 1.2.3.
    public let version: String

    /// Nil if the answer isn't a release with a tag such as v1.2.3.
    public init?(from data: Data) {
        struct Answer: Decodable { let tag_name: String }
        guard let tag = try? JSONDecoder().decode(Answer.self, from: data).tag_name,
              tag.range(of: #"^v[0-9]+\.[0-9]+\.[0-9]+$"#, options: .regularExpression) != nil else { return nil }
        version = String(tag.dropFirst())
    }

    public func isNewer(than installed: String) -> Bool {
        version.compare(installed, options: .numeric) == .orderedDescending
    }
}
