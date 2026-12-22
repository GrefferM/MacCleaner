import Core
import SwiftUI

struct MarkSafeButton: View {
    let groups: [FindingGroup]

    @Environment(CleanupStore.self) private var cleanup
    @Environment(\.searchQuery) private var query

    private var candidates: [Finding.ID] {
        groups.compactMap { $0.searched(query) }
            .flatMap { group in group.findings.flatMap { group.contexts[$0.id] ?? $0.children ?? [$0] } }
            .filter(\.isSafeToMark)
            .map(\.id)
    }

    var body: some View {
        let candidates = candidates

        Button { cleanup.markSafe(candidates) } label: {
            Label(String(localized: .cleanupMarkSafe), systemImage: "checkmark")
        }
        .buttonStyle(.borderless)
        .tint(.accentColor)
        .disabled(candidates.isEmpty)
        .focusedSceneValue(\.safeToMark, candidates)
    }
}
