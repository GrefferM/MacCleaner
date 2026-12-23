extension FactSection {
    public static func amount(size: Int64?, reclaimable: Int64?, details: [Fact] = []) -> FactSection {
        let size = size.map { Fact(.factSize, $0.formatted(.byteCount(style: .file))) }
        let reclaimable = reclaimable.map { Fact(.factReclaimable, $0.formatted(.byteCount(style: .file))) }

        return FactSection(.factsAmount, [size, reclaimable].compactMap(\.self) + details)
    }
}
