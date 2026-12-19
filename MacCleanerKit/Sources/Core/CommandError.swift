public enum CommandError: Error, Equatable {
    case notInstalled
    case failed(status: Int32, message: String)
    case timedOut
}
