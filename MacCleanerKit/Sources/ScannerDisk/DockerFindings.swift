import Core
import Foundation

struct DockerFindings: Sendable {
    private static let group = "Docker"

    let files: any FileReading
    let runner: any ProcessRunning
    let home: URL

    private var diskImage: URL {
        home.appending(path: "Library/Containers/com.docker.docker/Data/vms/0/data/Docker.raw")
    }

    func collect() async throws -> [Finding] {
        do {
            let output = try await runner.run(.dockerSystemDF)

            return try DockerUsageParser.parse(output.stdout).map(finding)
        } catch let error as CancellationError {
            throw error
        } catch CommandError.notInstalled {
            return try diskImageFinding(reason: String(localized: .dockerCliMissing)).map { [$0] } ?? []
        } catch {
            return try diskImageFinding(reason: error.localizedDescription).map { [$0] } ?? []
        }
    }

    private func finding(_ usage: DockerUsage) -> Finding {
        Finding(
            id: "disk.docker.\(usage.kind)",
            scanner: .disk,
            group: Self.group,
            title: title(usage.kind),
            summary: summary(usage.kind),
            subtitle: String(localized: .dockerUsageSubtitle(total: usage.total, active: usage.active)),
            category: .docker,
            size: usage.size,
            reclaimable: usage.reclaimable,
            facts: [
                FactSection(.factsOrigin, [Fact(.factSource, "Docker"), Fact(.factFoundBy, "docker system df")]),
                FactSection(
                    .factsAmount,
                    [
                        Fact(.factSize, usage.size.formatted(.byteCount(style: .file))),
                        Fact(.factReclaimable, usage.reclaimable.formatted(.byteCount(style: .file))),
                        Fact(.factTotal, "\(usage.total)"),
                        Fact(.factActive, "\(usage.active)"),
                    ]
                ),
            ],
            proposal: proposal(usage.kind)
        )
    }

    private func diskImageFinding(reason: String) throws -> Finding? {
        guard files.exists(diskImage) else { return nil }

        let size = try files.allocatedSize(of: diskImage).bytes

        return Finding(
            id: "disk.docker.diskImage",
            scanner: .disk,
            group: Self.group,
            title: String(localized: .dockerDiskImageTitle),
            summary: String(localized: .dockerDiskImageSummary),
            subtitle: String(localized: .dockerDiskImageSubtitle),
            category: .docker,
            paths: [diskImage],
            size: size,
            facts: [
                FactSection(.factsAmount, [Fact(.factSize, size.formatted(.byteCount(style: .file)))]),
                FactSection(.factsWithoutBreakdown, [Fact(.factReason, reason)]),
            ],
            proposal: SafetyProposal(.risky, because: .dockerDiskImageSafety)
        )
    }

    private func title(_ kind: DockerUsage.Kind) -> String {
        switch kind {
        case .images: String(localized: .dockerImagesTitle)
        case .containers: String(localized: .dockerContainersTitle)
        case .volumes: String(localized: .dockerVolumesTitle)
        case .buildCache: String(localized: .dockerCacheTitle)
        }
    }

    private func summary(_ kind: DockerUsage.Kind) -> String {
        switch kind {
        case .images: String(localized: .dockerImagesSummary)
        case .containers: String(localized: .dockerContainersSummary)
        case .volumes: String(localized: .dockerVolumesSummary)
        case .buildCache: String(localized: .dockerCacheSummary)
        }
    }

    private func proposal(_ kind: DockerUsage.Kind) -> SafetyProposal {
        switch kind {
        case .images:
            SafetyProposal(.review, because: .dockerImagesSafety)
        case .containers:
            SafetyProposal(.review, because: .dockerContainersSafety)
        case .volumes:
            SafetyProposal(.risky, because: .dockerVolumesSafety)
        case .buildCache:
            SafetyProposal(.safe, because: .dockerCacheSafety)
        }
    }
}
