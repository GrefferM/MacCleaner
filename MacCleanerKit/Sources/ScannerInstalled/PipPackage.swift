import Core
import Foundation

struct PipPackage {
    let url: URL
    let name: String
    let version: String
    let isRequested: Bool
    let isInstaller: Bool
    let requires: [String]
    let size: Int64

    var key: String { Self.normalized(name) }

    static func read(_ url: URL, files: any FileReading) -> PipPackage? {
        guard url.pathExtension == "dist-info" else { return nil }

        let metadata = text(url.appending(path: "METADATA"), files)
        let headers = metadata
            .split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
            .prefix { !$0.isEmpty }
        let fallback = url.deletingPathExtension().lastPathComponent
        let name = value("Name", in: headers).first ?? String(fallback.split(separator: "-").first ?? "")
        let installer = text(url.appending(path: "INSTALLER"), files).trimmingCharacters(in: .whitespacesAndNewlines)

        return PipPackage(
            url: url,
            name: name,
            version: value("Version", in: headers).first ?? String(fallback.split(separator: "-").last ?? ""),
            isRequested: files.exists(url.appending(path: "REQUESTED")),
            isInstaller: normalized(installer) == normalized(name),
            requires: value("Requires-Dist", in: headers).map(requirement),
            size: recordSize(text(url.appending(path: "RECORD"), files))
        )
    }

    static func normalized(_ name: String) -> String {
        name.lowercased().replacing(#/[-_.]+/#, with: "-")
    }

    private static func text(_ url: URL, _ files: any FileReading) -> String {
        (try? files.data(at: url)).flatMap { String(bytes: $0, encoding: .utf8) } ?? ""
    }

    private static func value(_ key: String, in headers: some Sequence<Substring>) -> [String] {
        headers.compactMap { line in
            line.hasPrefix("\(key): ") ? String(line.dropFirst(key.count + 2)) : nil
        }
    }

    private static func requirement(_ line: String) -> String {
        normalized(String(line.prefix { $0.isLetter || $0.isNumber || "-_.".contains($0) }))
    }

    private static func recordSize(_ record: String) -> Int64 {
        record.split(whereSeparator: \.isNewline)
            .compactMap { $0.split(separator: ",").last.flatMap { Int64($0) } }
            .reduce(0, +)
    }
}
