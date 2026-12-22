import Cleanup

extension CleanupItem {
    var place: String { url?.displayPath ?? command?.commandLine ?? "" }
}

extension CleanupEntry {
    var place: String { original?.displayPath ?? command ?? "" }
}
