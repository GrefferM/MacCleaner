import Foundation

extension ScanStore {
    var subtitle: String {
        if isScanning {
            let progress = LocalizedStringResource.shellSubtitleScanning(
                finished: finishedCount,
                total: scanningIDs.count
            )

            return String(localized: progress)
        }

        guard let lastScan else { return String(localized: .stateNotScanned) }

        let when = lastScan.formatted(.relative(presentation: .named))

        guard let duration = lastScanDuration else { return String(localized: .shellSubtitleLast(when: when)) }

        let length = duration.formatted(.units(allowed: [.minutes, .seconds], width: .abbreviated))

        return String(localized: .shellSubtitleLastDuration(when: when, duration: length))
    }
}
