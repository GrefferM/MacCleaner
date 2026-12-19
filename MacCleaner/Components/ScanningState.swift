import SwiftUI

struct ScanningState: View {
    let path: String?

    var body: some View {
        VStack(spacing: Spacing.medium) {
            ProgressView()
                .controlSize(.small)

            Text(.stateScanning)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.textPrimary)

            if let path {
                Text(path)
                    .font(.system(.callout, design: .monospaced))
                    .foregroundStyle(.textTertiary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
        }
        .padding(Spacing.extraLarge)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.bgSunken, in: .rect(cornerRadius: Radius.large))
    }
}

#Preview("Light") {
    ScanningState(path: "~/Library/Containers/com.docker.docker")
        .padding(Spacing.large)
        .frame(width: 600, height: 400)
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    ScanningState(path: "Docker")
        .padding(Spacing.large)
        .frame(width: 600, height: 400)
        .preferredColorScheme(.dark)
}
