import SwiftUI

struct InspectorToggle: View {
    @Binding var isPresented: Bool

    var body: some View {
        Button {
            isPresented.toggle()
        } label: {
            Label {
                Text(.actionInspector)
            } icon: {
                Image(systemName: "sidebar.right")
            }
        }
        .keyboardShortcut("i", modifiers: [.command, .option])
    }
}
