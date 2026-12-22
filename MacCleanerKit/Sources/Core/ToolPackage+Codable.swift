import Foundation

extension ToolPackage: Codable {
    private enum CodingKeys: CodingKey {
        case name
        case folder
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let name = try container.decode(String.self, forKey: .name)
        let folder = try container.decode(URL.self, forKey: .folder)

        guard let package = ToolPackage(name: name, folder: folder) else {
            throw DecodingError.dataCorruptedError(forKey: .name, in: container, debugDescription: name)
        }

        self = package
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        try container.encode(name, forKey: .name)
        try container.encode(folder, forKey: .folder)
    }
}
