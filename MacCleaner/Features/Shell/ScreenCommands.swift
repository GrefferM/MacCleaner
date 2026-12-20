import SwiftUI

struct ScreenCommands: Commands {
    @FocusedValue(\.screenSelection) private var selection

    var body: some Commands {
        CommandGroup(before: .sidebar) {
            ForEach(Array(Screen.allCases.enumerated()), id: \.element) { index, screen in
                Button(String(localized: screen.title)) { selection?.wrappedValue = screen }
                    .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: .command)
                    .disabled(selection == nil)
            }

            Divider()
        }
    }
}
