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
            title: "Ще не сканувалось",
            message: "Куди пішло місце: кеші, Docker, node_modules, IDE, моделі, Xcode.",
            actionTitle: "Сканувати",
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
