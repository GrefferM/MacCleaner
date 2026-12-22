import SwiftUI

struct PathText: View {
    let path: String

    var body: some View {
        Text(verbatim: path)
            .font(.path)
            .foregroundStyle(.textSecondary)
            .textSelection(.enabled)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.small)
            .background(.bgSunken, in: .rect(cornerRadius: Radius.medium))
    }
}
