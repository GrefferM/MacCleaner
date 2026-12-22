import Foundation

public struct SimctlRuntime: Sendable {
    private struct Record: Decodable {
        let identifier: UUID
        let runtimeIdentifier: String
        let path: String
        let sizeBytes: Int64
        let deletable: Bool
    }

    public let records: [UUID]
    public let runtimeIdentifier: String
    public let sizeBytes: Int64
    public let isDeletable: Bool

    public static func parse(_ output: Data) throws -> [SimctlRuntime] {
        let records = try JSONDecoder().decode([String: Record].self, from: output).values

        return Dictionary(grouping: records, by: \.path).values
            .compactMap { same in
                same.first.map { first in
                    SimctlRuntime(
                        records: same.map(\.identifier).sorted { $0.uuidString < $1.uuidString },
                        runtimeIdentifier: first.runtimeIdentifier,
                        sizeBytes: first.sizeBytes,
                        isDeletable: same.allSatisfy(\.deletable)
                    )
                }
            }
            .sorted { $0.runtimeIdentifier < $1.runtimeIdentifier }
    }
}
