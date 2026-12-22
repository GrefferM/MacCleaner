import Foundation

extension LaunchService: Codable {
    private enum CodingKeys: CodingKey {
        case label
        case plist
        case domain
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let label = try container.decode(String.self, forKey: .label)
        let plist = try container.decode(URL.self, forKey: .plist)
        let domain = try container.decode(Domain.self, forKey: .domain)

        guard let service = LaunchService(label: label, plist: plist, domain: domain) else {
            throw DecodingError.dataCorruptedError(forKey: .label, in: container, debugDescription: label)
        }

        self = service
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        try container.encode(label, forKey: .label)
        try container.encode(plist, forKey: .plist)
        try container.encode(domain, forKey: .domain)
    }
}
