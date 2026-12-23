import Core
import Foundation
@testable import ScannerMemory
import Testing

struct MemoryFindingsTests {
    private static let processes = """
          1     0   20480 /sbin/launchd
          100   1  204800 /Applications/Chat.app/Contents/MacOS/Chat
          101 100  102400 /Applications/Chat.app/Contents/Frameworks/Helper.app/Contents/MacOS/Helper
          102   1  512000 /System/Library/Frameworks/Virtualization.framework/VirtualMachine
          103 101   51200 /opt/homebrew/bin/node
          200   1  102400 /System/Library/CoreServices/Finder.app/Contents/MacOS/Finder
          201   1    1024 /usr/libexec/small
          300   1   30720 /usr/local/bin/agent
          400   1   81920 /Applications/Mac Cleaner.app/Contents/MacOS/Mac Cleaner
        """

    private static let apps = [
        RunningApp(pid: 100, name: "Chat", bundleID: "com.vendor.chat", isRegular: true),
        RunningApp(pid: 200, name: "Finder", bundleID: "com.apple.finder", isRegular: true),
        RunningApp(pid: 400, name: "Mac Cleaner", bundleID: "com.me.cleaner", isRegular: true),
    ]

    private var findings: [Finding] {
        let nodes = ProcessNode.parse(Self.processes) { _ in nil }
        let tree = ProcessTree(nodes) { $0 == 102 ? 100 : $0 }

        return MemoryFindings(apps: Self.apps, selfID: "com.me.cleaner").collect(tree)
    }

    private func finding(_ title: String) throws -> Finding {
        try #require(findings.first { $0.title == title })
    }

    @Test func helpersAndChildrenCountTowardsTheirApp() throws {
        let chat = try finding("Chat")
        let total: Int64 = 891_289_600

        #expect(chat.load?.memoryBytes == total)
        #expect(chat.status == "4")
        #expect(chat.service == .app(bundleID: "com.vendor.chat"))
        #expect(chat.safety == .review)
        #expect(findings.first?.title == "Chat")
    }

    @Test func systemIsProtectedAndSmallPartsAreJoined() throws {
        let finder = try finding("Finder")

        #expect(finder.safety == .protected)
        #expect(finder.service == nil)
        #expect(findings.last?.status == "2")
        #expect(findings.last?.owner == .macOS)
    }

    @Test func ownAppAndToolsCannotBeClosedHere() throws {
        #expect(try finding("Mac Cleaner").service == nil)
        #expect(try finding("agent").service == nil)
        #expect(try finding("agent").safety == .risky)
    }

    @Test func parsesTop() {
        let text = "Processes: 2 total\nPID    MEM\n412    841M+\n1999*  1G\n7      12K-\nbroken"

        #expect(ProcessMemory.parse(text) == [412: 881_852_416, 1999: 1_073_741_824, 7: 12_288])
    }

    @Test func cyclesEnd() {
        let nodes = ProcessNode.parse("10 11 1 /a\n11 10 1 /b") { _ in nil }

        #expect(ProcessTree(nodes) { _ in nil }.groups().flatMap(\.members).count == 2)
    }
}
