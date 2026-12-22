import Core

public protocol ServiceSwitching: Sendable {
    func disable(_ service: LaunchService) async throws
    func enable(_ service: LaunchService) async throws
    func disabledLabels() async throws -> Set<String>
}
