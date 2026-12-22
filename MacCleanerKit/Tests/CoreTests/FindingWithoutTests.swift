import Core
import Testing

struct FindingWithoutTests {
    private func finding(_ id: String, _ size: Int64, _ children: [Finding]? = nil) -> Finding {
        Finding(
            id: id,
            scanner: .disk,
            group: "a",
            title: id,
            summary: id,
            size: size,
            reclaimable: size,
            facts: [FactSection("a", [Fact("a", size.formatted(.byteCount(style: .file)))])],
            children: children
        )
    }

    @Test func recountsParent() throws {
        let parent = finding("p", 3_000_000, [finding("a", 1_000_000), finding("b", 2_000_000)])
        let left = try #require(parent.without(["a"]))

        #expect(left.children?.map(\.id) == ["b"])
        #expect(left.size == 2_000_000)
        #expect(left.facts.first?.facts.first?.value == Int64(2_000_000).formatted(.byteCount(style: .file)))
        #expect(parent.without(["a", "b"]) == nil)
        #expect(parent.without(["p"]) == nil)
        #expect(parent.without(["x"])?.size == 3_000_000)
    }
}
