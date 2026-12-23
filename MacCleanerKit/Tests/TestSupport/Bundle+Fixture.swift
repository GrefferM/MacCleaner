import Foundation

extension Bundle {
    public func fixture(_ name: String, _ ext: String) throws -> Data {
        guard let url = url(forResource: name, withExtension: ext, subdirectory: "Fixtures") else {
            throw CocoaError(.fileNoSuchFile)
        }

        return try Data(contentsOf: url)
    }
}
