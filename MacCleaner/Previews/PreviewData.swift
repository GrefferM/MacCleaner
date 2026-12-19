import Core
import SwiftUI

enum PreviewData {
    static let groups = [FindingGroup(id: "preview.docker", title: "Docker", color: .catDocker, findings: findings)]

    static let findings = [
        Finding(
            id: "preview.cache",
            scanner: .disk,
            group: "Docker",
            title: "Кеш збірки",
            summary: "Проміжні шари збірок образів.",
            subtitle: "120 шт., використовується 0",
            size: 5_500_000_000,
            reclaimable: 2_100_000_000,
            proposal: SafetyProposal(.safe, because: "Кеш відтвориться при наступній збірці.")
        ),
        Finding(
            id: "preview.volumes",
            scanner: .disk,
            group: "Docker",
            title: "Томи",
            summary: "Постійні дані контейнерів.",
            subtitle: "5 шт., використовується 2",
            size: 1_600_000_000,
            reclaimable: 240_000_000,
            proposal: SafetyProposal(.risky, because: "Томи зберігають дані баз.")
        ),
    ]
}
