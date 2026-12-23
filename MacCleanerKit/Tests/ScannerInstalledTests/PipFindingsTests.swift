import Core
import Foundation
@testable import ScannerInstalled
import Testing
import TestSupport

struct PipFindingsTests {
    private static let home = URL(filePath: "/Users/developer")

    private static let requires = [
        "stagehand": ["greenfox (<4.0.0,>=3.1.1)", "eventpy (<14,>=13)"],
        "eventpy": ["typing-extensions"],
        "fetch_cffi": ["cffi>=1.12.0", "certifi>=2024.2.2", "pytest; extra == \"dev\""],
        "cffi": ["pycparser; implementation_name != \"PyPy\""],
        "tabledb": ["namepy<3.0.0,>=1.16.0"],
        "printlab": ["pillow>=9.0.0", "charset-normalizer"],
    ]

    private func files() throws -> StubFiles {
        var files: [URL: Data] = [:]
        let lines = try #require(String(bytes: try Bundle.module.fixture("pip", "txt"), encoding: .utf8))

        for line in lines.split(separator: "\n") {
            let columns = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            let url = URL(filePath: columns[0].replacing("~", with: Self.home.path(percentEncoded: false)))
            let stem = url.deletingPathExtension().lastPathComponent
            let name = String(stem[..<(stem.lastIndex(of: "-") ?? stem.endIndex)])
            let version = String(stem[(stem.lastIndex(of: "-").map(stem.index(after:)) ?? stem.endIndex)...])
            let requires = (Self.requires[name] ?? []).map { "Requires-Dist: \($0)" }
            let metadata = (["Metadata-Version: 2.1", "Name: \(name)", "Version: \(version)"] + requires + ["", "Body"])

            files[url.appending(path: "METADATA")] = Data(metadata.joined(separator: "\n").utf8)
            files[url.appending(path: "INSTALLER")] = Data("\(columns[1])\n".utf8)
            let record = "\(name)/__init__.py,sha256=x,1000\r\n\(name)/a.py,sha256=y,500\r\n"

            files[url.appending(path: "RECORD")] = Data(record.utf8)

            if columns[2] == "requested" {
                files[url.appending(path: "REQUESTED")] = Data()
            }
        }

        let orphan = Self.home.appending(path: "Library/Python/3.9/lib/python/site-packages/six-1.17.0.dist-info")
        files[orphan.appending(path: "METADATA")] = Data("Name: six\nVersion: 1.17.0\n".utf8)
        files[orphan.appending(path: "RECORD")] = Data("six.py,sha256=z,4000\n".utf8)

        return StubFiles(files: files)
    }

    private func findings() throws -> [Finding] {
        PipFindings(files: try files(), home: Self.home).collect()
    }

    private func finding(_ title: String) throws -> Finding {
        try #require(try findings().first { $0.title == title })
    }

    @Test func packagesAreGroupedByPython() throws {
        let findings = try findings()

        #expect(Set(findings.map(\.group)) == ["Python 3.9 · користувач"])
        #expect(findings.count == 9)
        #expect(findings.allSatisfy { $0.source == .pip && $0.scanner == .installed })
    }

    @Test func pipItselfIsNotShown() throws {
        #expect(try findings().contains { $0.title == "pip" } == false)
    }

    @Test func requestedPackageIsReviewed() throws {
        let stagehand = try finding("stagehand")

        #expect(stagehand.safety == .review)
        #expect(stagehand.subtitle == "1.60.0")
        #expect(stagehand.size == 1_500)
    }

    @Test func dependencyNamesWhoNeedsIt() throws {
        let extensions = try finding("typing_extensions")

        #expect(extensions.safety == .protected)
        #expect(extensions.facts[1].facts.first?.value == "stagehand")
        #expect(try finding("pycparser").facts[1].facts.first?.value == "fetch_cffi")
    }

    @Test func dependencyNobodyNeedsIsReclaimable() throws {
        let six = try finding("six")

        #expect(six.safety == .review)
        #expect(six.reclaimable == 4_000)
    }
}
