import Core

extension FactSection {
    static func amount(size: Int64, reclaimable: Int64?) -> FactSection {
        let size = Fact(.factSize, size.formatted(.byteCount(style: .file)))
        let reclaimable = reclaimable.map { Fact(.factReclaimable, $0.formatted(.byteCount(style: .file))) }

        return FactSection(.factsAmount, [size] + [reclaimable].compactMap(\.self))
    }
}
