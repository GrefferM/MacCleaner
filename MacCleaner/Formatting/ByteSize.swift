extension Int64 {
    var fileSize: String {
        formatted(.byteCount(style: .file))
    }
}
