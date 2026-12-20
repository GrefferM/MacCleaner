import Core
import SwiftUI

struct DetailText: View {
    let text: String?

    private static let font = Font.system(size: 12)

    var body: some View {
        Text(text ?? "")
            .font(Self.font)
            .tone(.textSecondary)
            .truncationMode(.tail)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
