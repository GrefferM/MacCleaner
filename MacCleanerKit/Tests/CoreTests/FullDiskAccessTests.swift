import Core
import Foundation
import Testing

struct FullDiskAccessTests {
    private let home = URL(filePath: "/Users/test")
    private var probe: URL { home.appending(path: "Library/Application Support/com.apple.TCC/TCC.db") }

    @Test func grantedWhenProbeOpens() {
        let access = FullDiskAccess(files: StubFiles(openable: [probe]), home: home)
        #expect(access.isGranted)
    }

    @Test func deniedWhenProbeIsClosed() {
        let access = FullDiskAccess(files: StubFiles(openable: []), home: home)
        #expect(!access.isGranted)
    }
}
