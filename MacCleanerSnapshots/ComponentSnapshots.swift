import Core
@testable import MacCleaner
import SwiftUI
import Testing

@Suite(.serialized)
struct ComponentSnapshots {
    @Test func safetyBadge() async throws {
        let gallery = HStack(spacing: Spacing.small) {
            ForEach(Safety.allCases, id: \.self) { safety in
                SafetyBadge(safety: safety)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background)

        try await Snapshot.record(
            "safety-badge",
            size: CGSize(width: 440, height: 64),
            isWindowed: false,
            content: gallery
        )
    }

    @Test func emptyState() async throws {
        let state = EmptyState(
            symbol: "internaldrive",
            title: .stateNotScanned,
            message: Text(.screenDiskSummary),
            actionTitle: .actionScan,
            action: {}
        )
        .padding(Spacing.large)
        .background(.background)

        try await Snapshot.record(
            "empty-state",
            size: CGSize(width: 640, height: 420),
            isWindowed: false,
            content: state
        )
    }

    @Test func findingTableExpanded() async throws {
        let findings = SampleFindings.docker + SampleFindings.developer

        let groups = [DiskCategory.docker, .xcode, .caches].map { category in
            FindingGroup(
                id: "group.\(category)",
                title: String(localized: category.title),
                color: category.color,
                findings: findings.filter { $0.category == category }
            )
        }

        let expanded: Set<String> = ["group.docker", "group.caches", "disk.docker.diskImage"]

        try await Snapshot.record(
            "finding-table-expanded",
            size: CGSize(width: 860, height: 640),
            content: FindingTable(groups: groups, expanded: expanded, focus: "disk.docker.Кеш збірки")
        )
    }

    @Test func topFindingsExpanded() async throws {
        let groups = FindingGroup.byCategory(SampleFindings.docker + SampleFindings.developer).byReclaimable

        let view = TopFindingsView(
            groups: groups,
            isLive: false,
            onOpen: { _ in },
            onFocus: { _ in },
            expanded: ["group.xcode", "group.caches"]
        )
        .padding(Spacing.large)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(.bgWindow)

        try await Snapshot.record("top-findings-expanded", size: CGSize(width: 900, height: 640), content: view)
    }

    @Test func accessBanner() async throws {
        let banners = VStack(spacing: Spacing.medium) {
            AccessBanner(isAwaitingRestart: false, onOpenSettings: {}, onRestart: {})
            AccessBanner(isAwaitingRestart: true, onOpenSettings: {}, onRestart: {})
        }
        .padding(Spacing.large)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background)

        try await Snapshot.record(
            "access-banner",
            size: CGSize(width: 900, height: 240),
            isWindowed: false,
            content: banners
        )
    }
}
