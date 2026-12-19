struct DockerUsageRow: Decodable {
    let type: String
    let size: String
    let reclaimable: String
    let totalCount: String
    let active: String

    enum CodingKeys: String, CodingKey {
        case type = "Type"
        case size = "Size"
        case reclaimable = "Reclaimable"
        case totalCount = "TotalCount"
        case active = "Active"
    }
}
