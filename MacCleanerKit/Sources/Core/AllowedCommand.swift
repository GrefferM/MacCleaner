public enum AllowedCommand: Sendable {
    case dockerSystemDF

    var executables: [String] {
        switch self {
        case .dockerSystemDF:
            [
                "/usr/local/bin/docker",
                "/opt/homebrew/bin/docker",
                "/Applications/Docker.app/Contents/Resources/bin/docker",
            ]
        }
    }

    var arguments: [String] {
        switch self {
        case .dockerSystemDF: ["system", "df", "--format", "{{json .}}"]
        }
    }
}
