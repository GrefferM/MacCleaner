import Core
import Foundation

struct CommandLineTools: Sendable {
    static let url = URL(filePath: "/Library/Developer/CommandLineTools")

    let files: any FileReading

    func collect() async throws -> [Finding] {
        guard files.exists(Self.url) else { return [] }

        let size = try files.size(of: Self.url)
        let installed = files.created(Self.url)

        return [
            Finding(
                id: "installed.clt",
                scanner: .installed,
                group: String(localized: .installedAppleGroup),
                title: String(localized: .installedCltTitle),
                summary: String(localized: .installedCltSummary),
                paths: [Self.url],
                size: size,
                source: .system,
                facts: [
                    FactSection(
                        .installedFactsOrigin,
                        [
                            Fact(.installedFactSource, String(localized: .installedSourceXcodeSelect)),
                            Fact(.installedFactInstalled, installed?.formatted(date: .long, time: .omitted) ?? "—"),
                        ]
                    ),
                    FactSection.amount(size: size, reclaimable: nil),
                ],
                owner: .macOS,
                proposal: SafetyProposal(.protected, because: .installedCltSafety)
            ),
        ]
    }
}
