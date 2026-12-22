import SwiftUI

struct RunningBanner: View {
    let names: [String]
    let detail: LocalizedStringResource

    var body: some View {
        NoticeBanner(title: .cleanupRunningTitle(apps: names.joined(separator: ", ")), detail: detail)
    }
}
