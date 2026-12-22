import Core
import Foundation

struct DockerVolume: Decodable {
    let name: String
    let size: Int64?
    let isAttached: Bool

    private enum CodingKeys: String, CodingKey {
        case name = "Name"
        case size = "Size"
        case links = "Links"
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        name = try container.decode(String.self, forKey: .name)
        size = DockerSize.bytes(try container.decode(String.self, forKey: .size))
        isAttached = try container.decode(String.self, forKey: .links) != "0"
    }

    static func parse(_ output: Data) throws -> [DockerVolume] {
        try JSONDecoder().decode([DockerVolume]?.self, from: output) ?? []
    }
}
