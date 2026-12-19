import SwiftUI

struct InspectorPane<Content: View>: View {
    @ViewBuilder let content: Content

    private var width: CGFloat { 320 }
    private var separatorWidth: CGFloat { 1 }

    var body: some View {
        content
            .frame(width: width)
            .frame(maxHeight: .infinity)
            .background(.bgSidebar, ignoresSafeAreaEdges: [])
            .overlay(alignment: .leading) {
                Rectangle()
                    .fill(.separatorLine)
                    .frame(width: separatorWidth)
            }
    }
}
