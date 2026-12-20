import Foundation

extension ReadOnlyFS: VolumeReading {
    private static let volumeKeys: Set<URLResourceKey> = [
        .volumeTotalCapacityKey,
        .volumeAvailableCapacityForImportantUsageKey,
    ]

    public func usage(of url: URL) throws -> VolumeUsage {
        let values = try url.resourceValues(forKeys: Self.volumeKeys)

        return VolumeUsage(
            total: Int64(values.volumeTotalCapacity ?? 0),
            available: values.volumeAvailableCapacityForImportantUsage ?? 0
        )
    }
}
