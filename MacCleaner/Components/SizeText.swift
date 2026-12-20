import Core
import SwiftUI

struct SizeText: View {
    let bytes: Int64?
    var isBlank = false
    var isMuted = false

    var body: some View {
        Text(isBlank ? "" : bytes?.fileSize ?? String(localized: .valueNone))
            .monospacedDigit()
            .tone(isMuted ? .textTertiary : .textPrimary)
            .frame(maxWidth: .infinity, alignment: .trailing)
    }
}
