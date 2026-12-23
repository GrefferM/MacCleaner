import CoreServices
import Foundation
import Security

public struct ReadOnlyFS: FileReading {
    public init() {}

    public func exists(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path(percentEncoded: false))
    }

    public func contents(of directory: URL) throws -> [URL] {
        try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
    }

    public func data(at url: URL) throws -> Data {
        try Data(contentsOf: url)
    }

    public func canOpen(_ url: URL) -> Bool {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return false }

        try? handle.close()

        return true
    }

    public func signature(of url: URL) -> Signature? {
        var code: SecStaticCode?
        var info: CFDictionary?
        let flags = SecCSFlags(rawValue: kSecCSSigningInformation)

        let isBundle = (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true

        guard isBundle || canOpen(url),
            SecStaticCodeCreateWithPath(url as CFURL, [], &code) == errSecSuccess,
            let code,
            SecCodeCopySigningInformation(code, flags, &info) == errSecSuccess,
            let values = info as? [String: Any]
        else { return nil }

        guard let leaf = (values[kSecCodeInfoCertificates as String] as? [SecCertificate])?.first,
            let summary = SecCertificateCopySubjectSummary(leaf) as String?
        else { return .unsigned }

        return .signed(summary.replacing(#/^[A-Za-z ]+:\s/#, with: ""))
    }

    public func lastUsed(_ url: URL) -> Date? {
        guard let item = MDItemCreateWithURL(kCFAllocatorDefault, url as CFURL) else { return nil }

        return MDItemCopyAttribute(item, kMDItemLastUsedDate) as? Date
    }

    public func lastOpened(_ url: URL) -> Date? {
        try? url.resourceValues(forKeys: [.contentAccessDateKey]).contentAccessDate
    }

    public func created(_ url: URL) -> Date? {
        try? url.resourceValues(forKeys: [.creationDateKey]).creationDate
    }

    public func modified(_ url: URL) -> Date? {
        try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
    }

    public func isExecutable(_ url: URL) -> Bool {
        let values = try? url.resourceValues(forKeys: [.isRegularFileKey, .isExecutableKey])

        return values?.isRegularFile == true && values?.isExecutable == true
    }

    public func resolved(_ url: URL) -> URL {
        url.resolvingSymlinksInPath()
    }

    public func linkDestination(_ url: URL) -> URL? {
        guard let path = try? FileManager.default.destinationOfSymbolicLink(atPath: url.itemPath)
        else { return nil }

        return URL(filePath: path, relativeTo: url.deletingLastPathComponent()).standardizedFileURL
    }
}
