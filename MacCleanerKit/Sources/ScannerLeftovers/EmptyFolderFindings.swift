import Core
import Foundation

struct EmptyFolderFindings: Sendable {
    let files: any FileReading
    let home: URL

    func collect() -> [Finding] {
        AppFolder(files: files, home: home).leftovers().map(finding)
    }

    private func finding(_ folder: URL) -> Finding {
        Finding(
            id: "leftovers.folder.\(folder.itemPath)",
            scanner: .leftovers,
            group: String(localized: .leftoversFoldersGroup),
            title: folder.lastPathComponent,
            summary: String(localized: .leftoversFolderSummary),
            subtitle: folder.tildePath(home: home),
            paths: [folder],
            status: String(localized: .leftoversStatusEmpty),
            evidence: [String(localized: .leftoversEvidenceEmptyFolder)],
            flags: [.ownerMissing],
            owner: .missingApp(folder.lastPathComponent),
            removal: .trash,
            proposal: SafetyProposal(.safe, because: .leftoversFolderSafety)
        )
    }
}
