import Core
import Foundation

struct CoverageItem: Identifiable {
    enum Status {
        case done
        case skipped
        case failed
        case todo
    }

    let category: DiskCategory
    let status: Status
    let detail: String

    var id: DiskCategory { category }

    static func items(states: [DiskCategory: CoverageState], findings: [Finding], failure: String?) -> [CoverageItem] {
        DiskCategory.allCases.map { category in
            let found = findings.filter { $0.category == category }
            let (status, detail) = describe(states[category], found: found, failure: failure)

            return CoverageItem(category: category, status: status, detail: String(localized: detail))
        }
    }

    private static func describe(
        _ state: CoverageState?,
        found: [Finding],
        failure: String?
    ) -> (Status, LocalizedStringResource) {
        switch state {
        case .checked: (.done, amount(of: found))
        case let .skipped(reason): (.skipped, .coverageSkipped(reason: reason))
        case let .failed(reason): (.failed, .coverageFailed(reason: reason))
        case nil: failure.map { (.failed, .coverageFailed(reason: $0)) } ?? (.todo, .coverageTodo)
        }
    }

    private static func amount(of findings: [Finding]) -> LocalizedStringResource {
        let size = findings.reduce(0) { $0 + ($1.size ?? 0) }

        if findings.reclaimableBytes > 0 {
            return .coverageReclaimable(size: findings.reclaimableBytes.fileSize)
        }

        return size > 0 ? .coverageSize(size: size.fileSize) : .coverageNothing
    }
}
