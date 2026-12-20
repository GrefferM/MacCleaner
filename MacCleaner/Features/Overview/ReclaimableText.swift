import Core
import SwiftUI

struct ReclaimableText: View {
    let bytes: Int64?
    let help: String

    var body: some View {
        Text(bytes?.fileSize ?? String(localized: .valueNone))
            .monospacedDigit()
            .foregroundStyle(bytes == nil ? .textTertiary : .textPrimary)
            .help(help)
    }
}
