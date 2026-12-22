import Core
import Foundation

struct DockerVolumeFindings: Sendable {
    let runner: any ProcessRunning

    func collect(_ usage: [DockerUsage]) async throws -> [Finding] {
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
            group: DockerFindings.group,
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
            owner: .docker,
            removal: removal(volume),
            proposal: SafetyProposal(.risky, because: .dockerVolumesSafety)
        )
    }

    private func removal(_ volume: DockerVolume) -> Removal {
        guard !volume.isAttached else { return .blocked(String(localized: .dockerVolumeBlocked)) }

        return DockerVolumeName(volume.name).map { .command(.dockerVolume($0)) } ?? .unsupported
    }
}
