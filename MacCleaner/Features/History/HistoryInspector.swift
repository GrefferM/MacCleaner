import Cleanup
import Core
import SwiftUI

struct HistoryInspector: View {
    let entry: CleanupEntry
    let operationCount: Int
    let isPresent: Bool
    let onRestore: () -> Void

    private static let titleFont = Font.system(size: 15, weight: .semibold)

    private var state: HistoryState { HistoryState(entry, isPresent: isPresent) }

    private var placeTitle: LocalizedStringResource {
        if entry.service != nil { return .historyWhatService }

        return entry.command == nil ? .historyOriginal : .historyCommand
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.regular) {
                VStack(alignment: .leading, spacing: Spacing.small) {
                    Text(verbatim: entry.title)
                        .font(Self.titleFont)
                        .foregroundStyle(.textPrimary)

                    HistoryBadge(state: state)
                }

                InspectorSection(title: String(localized: .historyWhat)) {
                    if let reason = state.reason {
                        Text(verbatim: reason)
                            .foregroundStyle(.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    FactList(facts: [
                        Fact(.historyFactDate, entry.date.formatted(date: .abbreviated, time: .shortened)),
                        Fact(.historyFactOperation, operationCount.formatted()),
                        Fact(.columnBytes, entry.size.fileSize),
                    ])
                }

                InspectorSection(title: String(localized: placeTitle)) {
                    PathText(path: entry.place)
                }

                if isPresent, entry.service != nil {
                    Button(String(localized: .serviceEnable), action: onRestore)
                        .buttonStyle(.borderedProminent)
                }

                if isPresent, let trashed = entry.trashed {
                    InspectorSection(title: String(localized: .historyStateTrashed)) {
                        PathText(path: trashed.displayPath)

                        Text(.historyTrashNote)
                            .foregroundStyle(.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    HStack(spacing: Spacing.small) {
                        Button(String(localized: .historyRestore), action: onRestore)
                            .buttonStyle(.borderedProminent)

                        Button(String(localized: .historyReveal)) { FileActions.reveal([trashed]) }
                    }
                }
            }
            .font(.callout)
            .padding(Spacing.regular)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
