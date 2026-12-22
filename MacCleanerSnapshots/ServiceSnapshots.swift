import Core
@testable import MacCleaner
import SwiftUI
import Testing

@Suite(.serialized)
struct ServiceSnapshots {
    private static let size = CGSize(width: 980, height: 560)

    private func finding(_ title: String, _ state: RunState, _ domain: LaunchService.Domain?) -> Finding {
        let plist = URL(filePath: "/Library/LaunchAgents/\(title).plist")

        let control = domain.flatMap { domain in
            LaunchService(label: title, plist: plist, domain: domain).map {
                domain == .user ? ServiceControl.agent($0) : .daemon($0)
            }
        }

        return Finding(
            id: title,
            scanner: .background,
            group: "a",
            title: title,
            summary: "Агент launchd: запускає програму від твого імені.",
            paths: [plist],
            state: state,
            removal: .blocked("a"),
            service: control ?? .loginItem,
            proposal: SafetyProposal(.review, because: "a")
        )
    }

    @Test func inspectors() async throws {
        let agent = finding("com.globex.keystone.agent", .loaded, .user)

        let findings = [
            agent,
            finding("com.vendor.agent", .disabled, .user),
            finding("com.docker.vmnetd", .running(pid: 1), .system),
        ]

        let actions = ServiceActions(failures: [agent.id: "Команда виконалась, але стан агента не змінився"])

        let view = HStack(alignment: .top, spacing: 0) {
            ForEach(findings) { finding in
                InspectorPane {
                    FindingInspector(finding: finding, symbol: "bolt", onReveal: {}, onCopy: {})
                }
            }
        }
        .environment(\.serviceActions, actions)
        .background(.bgWindow)

        try await Snapshot.record("service-inspectors", size: Self.size, isWindowed: false, content: view)
    }
}
