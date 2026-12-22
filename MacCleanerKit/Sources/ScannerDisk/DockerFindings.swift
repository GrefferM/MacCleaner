import Core
import Foundation

struct DockerFindings: Sendable {
    private static let group = "Docker"
    private static let owner = Owner.apps([Owner.App(name: "Docker", bundleID: "com.docker.docker")])

    let files: any FileReading
    let runner: any ProcessRunning
    let home: URL

    private var diskImage: URL { DockerDisk.url(home: home) }

    func collect() async throws -> SectionResult {
        let contents: [Finding]
        let reason: String?

        do {
            let output = try await runner.run(.dockerSystemDF)

            let usage = try DockerUsageParser.parse(output.stdout)
            let volumes = try await volumes(usage)

            contents = usage.filter { $0.kind != .volumes || volumes.isEmpty }.map(finding) + volumes
            reason = nil
        } catch let error as CancellationError {
            throw error
        } catch CommandError.notInstalled {
            contents = []
            reason = String(localized: .dockerCliMissing)
        } catch is CommandError {
            contents = []
            reason = String(localized: .dockerNotResponding)
        } catch {
            contents = []
            reason = error.localizedDescription
        }

        let image = try diskImageFinding(contents: contents, unavailableBecause: reason)

        return SectionResult(image.map { [$0] } ?? [], skipped: reason)
    }

    private func volumes(_ usage: [DockerUsage]) async throws -> [Finding] {
        guard usage.contains(where: { $0.kind == .volumes && $0.total > 0 }) else { return [] }

        do {
            return try DockerVolume.parse(await runner.run(.dockerVolumes).stdout).map(finding)
        } catch let error as CancellationError {
            throw error
        } catch {
            return []
        }
    }

    private func finding(_ volume: DockerVolume) -> Finding {
        let name = volume.name.wholeMatch(of: #/[0-9a-f]{64}/#) == nil ? volume.name : "\(volume.name.prefix(12))…"
        let reclaimable = volume.isAttached ? 0 : volume.size

        return Finding(
            id: "disk.docker.volume.\(volume.name)",
            scanner: .disk,
            group: Self.group,
            title: String(localized: .dockerVolumeTitle(name: name)),
            summary: String(localized: .dockerVolumesSummary),
            subtitle: String(localized: volume.isAttached ? .dockerVolumeAttached : .dockerVolumeDetached),
            category: .docker,
            size: volume.size,
            reclaimable: reclaimable,
            facts: [
                FactSection(
                    .factsOrigin,
                    [
                        Fact(.factSource, "Docker"),
                        Fact(.factName, volume.name),
                        Fact(.factFoundBy, AllowedCommand.dockerVolumes.commandLine),
                    ]
                ),
                .amount(size: volume.size ?? 0, reclaimable: reclaimable),
            ],
            owner: Self.owner,
            removal: removal(volume),
            proposal: proposal(.volumes)
        )
    }

    private func removal(_ volume: DockerVolume) -> Removal {
        guard !volume.isAttached else { return .blocked(String(localized: .dockerVolumeBlocked)) }

        return DockerVolumeName(volume.name).map { .command(.dockerVolume($0)) } ?? .unsupported
    }

    private func removal(_ usage: DockerUsage) -> Removal {
        guard usage.reclaimable > 0 else { return .blocked(String(localized: .dockerNothingUnused)) }

        return switch usage.kind {
        case .images: .command(.dockerImages)
        case .containers: .command(.dockerContainers)
        case .buildCache: .command(.dockerBuildCache)
        case .volumes: .blocked(String(localized: .dockerVolumesUnlisted))
        }
    }

    private func finding(_ usage: DockerUsage) -> Finding {
        Finding(
            id: "disk.docker.\(usage.kind)",
            scanner: .disk,
            group: Self.group,
            title: title(usage.kind),
            summary: summary(usage.kind),
            subtitle: subtitle(usage),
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
            owner: Self.owner,
            removal: removal(usage),
            proposal: proposal(usage.kind)
        )
    }

    private func diskImageFinding(contents: [Finding], unavailableBecause reason: String?) throws -> Finding? {
        let measured = files.exists(diskImage) ? try files.allocatedSize(of: diskImage).bytes : nil
        let contentsSize = contents.isEmpty ? nil : contents.reduce(0) { $0 + ($1.size ?? 0) }

        guard let size = measured ?? contentsSize else { return nil }

        let reclaimable = reason == nil ? contents.reduce(0) { $0 + ($1.reclaimable ?? 0) } : nil

        return Finding(
            id: "disk.docker.diskImage",
            scanner: .disk,
            group: Self.group,
            title: String(localized: .dockerDiskImageTitle),
            summary: String(localized: reason == nil ? .dockerDiskImageSummaryRunning : .dockerDiskImageSummary),
            subtitle: String(localized: reason == nil ? .dockerDiskImageContents : .dockerDiskImageSubtitle),
            category: .docker,
            paths: measured == nil ? [] : [diskImage],
            size: size,
            reclaimable: reclaimable,
            facts: facts(size: size, reclaimable: reclaimable, unavailableBecause: reason),
            owner: Self.owner,
            children: contents.isEmpty ? nil : contents,
            removal: contents.isEmpty ? .blocked(String(localized: .dockerStartFirst)) : .parts,
            proposal: SafetyProposal(.risky, because: .dockerDiskImageSafety)
        )
    }

    private func facts(size: Int64, reclaimable: Int64?, unavailableBecause reason: String?) -> [FactSection] {
        let amount = FactSection.amount(size: size, reclaimable: reclaimable)

        guard let reason else { return [amount] }

        return [amount, FactSection(.factsWithoutBreakdown, [Fact(.factReason, reason)])]
    }

    private func subtitle(_ usage: DockerUsage) -> String {
        switch usage.kind {
        case .containers:
            String(localized: .dockerContainersSubtitle(total: usage.total, running: usage.active))
        case .volumes:
            String(localized: .dockerVolumesSubtitle(total: usage.total, attached: usage.active))
        case .images, .buildCache:
            String(localized: .dockerUsageSubtitle(total: usage.total, active: usage.active))
        }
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
