import Core
import SwiftUI

struct SafetyFilterMenu: View {
    @Binding var selection: Safety?

    private static let symbol = "line.3.horizontal.decrease"

    var body: some View {
        Menu {
            Picker(selection: $selection) {
                Text(.filterAll)
                    .tag(Safety?.none)

                Divider()

                ForEach(Safety.allCases, id: \.self) { level in
                    Label {
                        Text(level.title)
                    } icon: {
                        Image(systemName: level.symbol)
                    }
                    .tag(Safety?.some(level))
                }
            } label: {
                Text(.filterLabel)
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            Label {
                Text(selection?.title ?? .filterAll)
            } icon: {
                Image(systemName: Self.symbol)
                    .foregroundStyle(selection == nil ? AnyShapeStyle(.primary) : AnyShapeStyle(.tint))
            }
            .labelStyle(.titleAndIcon)
        }
        .fixedSize()
        .accessibilityLabel(Text(.filterLabel))
    }
}
