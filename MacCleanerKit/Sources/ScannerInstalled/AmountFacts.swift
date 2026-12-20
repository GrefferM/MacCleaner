import Core

extension FactSection {
    static func amount(size: Int64?, reclaimable: Int64?) -> FactSection {
        let size = size.map { Fact(.installedFactSize, $0.formatted(.byteCount(style: .file))) }
        let reclaimable = reclaimable.map { Fact(.installedFactReclaimable, $0.formatted(.byteCount(style: .file))) }

        return FactSection(.installedFactsAmount, [size, reclaimable].compactMap(\.self))
    }
}
