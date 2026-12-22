import Cleanup
import Core
import Foundation

extension CleanupSession {
    var title: LocalizedStringResource {
        let done = trashedEntries.count + removedEntries.count
        let total = chosen.count

        return switch (phase, scope) {
        case (.planning, _): .cleanupPlanning
        case (.confirming, .trash): .cleanupConfirmTitle(count: total)
        case (.confirming, .permanent): .cleanupConfirmTitlePermanent(count: total)
        case (.confirming, .mixed): .cleanupConfirmTitleMixed(count: total)
        case (.running, .trash): .cleanupRunning
        case (.running, _): .cleanupRunningMixed
        case (.finished, _) where isRestored: .cleanupRestoredTitle(done: restoredCount, total: total)
        case (.finished, .trash) where wasStopped: .cleanupStoppedTitle(done: done, total: total)
        case (.finished, _) where wasStopped: .cleanupStoppedTitleMixed(done: done, total: total)
        case (.finished, .trash): .cleanupResultTitle(done: done, total: total)
        case (.finished, _): .cleanupResultTitleMixed(done: done, total: total)
        }
    }

    var detail: LocalizedStringResource? {
        switch phase {
        case .planning: nil
        case .confirming: confirmDetail
        case .running: scope == .trash ? .cleanupRunningDetail : .cleanupRunningDetailMixed
        case .finished: resultDetail
        }
    }

    private var confirmDetail: LocalizedStringResource {
        let permanent = chosenItems.filter { $0.command != nil }.reduce(0) { $0 + $1.size }

        return switch scope {
        case .trash: .cleanupConfirmDetail(size: chosenSize.fileSize)
        case .permanent: .cleanupConfirmDetailPermanent(size: permanent.fileSize)
        case .mixed:
            .cleanupConfirmDetailMixed(trash: (chosenSize - permanent).fileSize, permanent: permanent.fileSize)
        }
    }

    private var resultDetail: LocalizedStringResource? {
        switch (trashedEntries.isEmpty, removedEntries.isEmpty) {
        case (true, true): isRestored ? .cleanupRestoredDetail : nil
        case (false, true): .cleanupResultDetail(size: trashedSize.fileSize)
        case (true, false): .cleanupResultDetailPermanent(size: removedSize.fileSize)
        case (false, false):
            .cleanupResultDetailMixed(trash: trashedSize.fileSize, permanent: removedSize.fileSize)
        }
    }
}
