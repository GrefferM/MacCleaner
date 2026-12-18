import SwiftUI

struct SidebarView: View {
    @Binding var selection: Screen?
    let hasFullDiskAccess: Bool

    var body: some View {
        List(selection: $selection) {
            row(.overview)
            Section("Сканери") {
                ForEach(Screen.scanners, id: \.self, content: row)
            }
            Section("Підсумок") {
                row(.report)
            }
        }
    }

    private func row(_ screen: Screen) -> some View {
        Label {
            HStack {
                Text(screen.title)
                Spacer()
                if screen.needsFullDiskAccess && !hasFullDiskAccess {
                    Image(systemName: "lock")
                        .imageScale(.small)
                        .foregroundStyle(.textTertiary)
                        .help("Немає повного доступу до диска")
                }
            }
        } icon: {
            Image(systemName: screen.symbol)
        }
        .tag(screen)
    }
}
