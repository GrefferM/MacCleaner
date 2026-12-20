import Foundation

extension Int64 {
    var fileSize: String {
        formatted(.byteCount(style: .file))
    }

    var memorySize: String {
        formatted(.byteCount(style: .memory))
    }

    var fileSizeNumber: String {
        let formatter = ByteCountFormatter()

        formatter.countStyle = .file
        formatter.includesUnit = false

        return formatter.string(fromByteCount: self)
    }
}
