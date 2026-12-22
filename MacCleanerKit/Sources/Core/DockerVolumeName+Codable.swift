extension DockerVolumeName: Codable {
    private enum CodingKeys: CodingKey {
        case value
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let value = try container.decode(String.self, forKey: .value)

        guard let name = DockerVolumeName(value) else {
            throw DecodingError.dataCorruptedError(forKey: .value, in: container, debugDescription: value)
        }

        self = name
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        try container.encode(value, forKey: .value)
    }
}
