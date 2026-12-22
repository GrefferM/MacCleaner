import Core
import SwiftUI

struct MarkCommands: Commands {
    let cleanup: CleanupStore

    @FocusedValue(\.safeToMark) private var candidates

    var body: some Commands {
        CommandGroup(after: .pasteboard) {
            Divider()

            Button(String(localized: .cleanupMarkSafe)) { cleanup.markSafe(candidates ?? []) }
                .disabled(candidates?.isEmpty != false)
        }
    }
}
