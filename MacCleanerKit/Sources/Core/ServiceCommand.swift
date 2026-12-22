import Foundation

public enum ServiceCommand: Hashable, Sendable {
    case disable(LaunchService)
    case enable(LaunchService)

    package static let executables = ["/bin/launchctl"]

    package var steps: [[String]] {
        switch self {
        case let .disable(service):
            [["disable", service.target], ["bootout", service.target]]
        case let .enable(service):
            [
                ["enable", service.target],
                ["bootstrap", service.domainTarget, service.plist.path(percentEncoded: false)],
            ]
        }
    }

    public var commandLine: String {
        let tool = service.domain == .system ? "sudo launchctl" : "launchctl"

        return steps
            .map { step in ([tool] + step.map(Self.quoted)).joined(separator: " ") }
            .joined(separator: " && ")
    }

    private var service: LaunchService {
        switch self {
        case let .disable(service), let .enable(service): service
        }
    }

    private static func quoted(_ argument: String) -> String {
        guard argument.wholeMatch(of: #/[A-Za-z0-9._@+\/-]+/#) == nil else { return argument }

        return "'\(argument.replacing("'", with: "'\\''"))'"
    }
}
