import Core
import Foundation
import Testing
import TestSupport

struct SignerTests {
    private let files = ReadOnlyFS()

    @Test func systemBinaryHasSigner() {
        #expect(files.signature(of: URL(filePath: "/bin/ls")) != nil)
    }

    @Test func appBundleHasSigner() {
        #expect(files.signature(of: URL(filePath: "/System/Applications/Calculator.app")) != nil)
    }

    @Test func plainFileHasNoSigner() throws {
        let directory = try TemporaryDirectory()
        let file = try directory.file("tool", bytes: 64)

        #expect(files.signature(of: file) == .unsigned)
    }
}
