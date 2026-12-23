import Foundation
import Testing
import TestSupport

enum SampleMac {
    static let home = URL(filePath: "/Users/developer")

    private static let units: [Character: Double] = ["B": 1, "K": 1_024, "M": 1_048_576, "G": 1_073_741_824]

    static func files(extra: [URL: Int64] = [:]) throws -> StubFiles {
        let files = try apps().merging(try launchd()) { $1 }.merging(try system()) { $1 }
        let sizes = try caches().merging(try bins()) { $1 }.merging(extra) { $1 }

        return StubFiles(sizes: sizes, files: files)
    }

    static func caches() throws -> [URL: Int64] {
        try lines("caches-du").reduce(into: [:]) { sizes, line in
            let columns = line.split(separator: "\t", maxSplits: 1)
            let size = columns[0].trimmingCharacters(in: .whitespaces)
            let unit = try #require(size.last.flatMap { units[$0] })
            let value = try #require(Double(size.dropLast()))

            sizes[URL(filePath: String(columns[1]))] = Int64(value * unit)
        }
    }

    private static func apps() throws -> [URL: Data] {
        try lines("apps").reduce(into: [:]) { files, line in
            let columns = line.components(separatedBy: " | ")
            let plist = ["CFBundleIdentifier": columns[1]]
            let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)

            files[URL(filePath: "/Applications/\(columns[0])/Contents/Info.plist")] = data
        }
    }

    private static func launchd() throws -> [URL: Data] {
        try lines("launchd").reduce(into: [:]) { files, line in
            let columns = line.split(separator: " ", maxSplits: 1).map(String.init)
            let plist = ["Program": columns[1]]
            let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)

            files[URL(filePath: columns[0])] = data
        }
    }

    private static func system() throws -> [URL: Data] {
        try lines("system-paths").reduce(into: [:]) { $0[URL(filePath: $1)] = Data() }
    }

    private static func bins() throws -> [URL: Int64] {
        let names = try lines("bins")

        return Dictionary(uniqueKeysWithValues: names.map { (URL(filePath: "/opt/homebrew/bin/\($0)"), 1) })
    }

    private static func lines(_ name: String) throws -> [String] {
        let text = try #require(String(bytes: try Bundle.module.fixture(name, "txt"), encoding: .utf8))

        return text.split(separator: "\n").map(String.init).filter { !$0.isEmpty }
    }
}
