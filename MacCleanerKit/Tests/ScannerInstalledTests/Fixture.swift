import Foundation
import Testing

enum Fixture {
    static func data(_ name: String, _ ext: String) throws -> Data {
        let url = try #require(Bundle.module.url(forResource: name, withExtension: ext, subdirectory: "Fixtures"))

        return try Data(contentsOf: url)
    }
}
