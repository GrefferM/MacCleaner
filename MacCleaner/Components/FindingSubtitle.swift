import Core
import SwiftUI

struct FindingSubtitle: View {
    let finding: Finding

    var body: some View {
        if let subtitle = finding.subtitle {
            Text(subtitle)
                .font(.detail)
                .tone(.textTertiary)
                .truncationMode(.tail)
        } else if let path = finding.paths.first?.displayPath {
            Text(path)
                .font(.path)
                .tone(.textTertiary)
                .truncationMode(.middle)
        }
    }
}
