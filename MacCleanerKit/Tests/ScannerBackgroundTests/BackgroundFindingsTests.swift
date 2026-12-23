import Core
import Foundation
@testable import ScannerBackground
import Testing
import TestSupport

struct BackgroundFindingsTests {
    private static let home = URL(filePath: "/Users/developer")

    private static let processes = """
          412   0,4  18624 /Library/PrivilegedHelperTools/com.docker.vmnetd
         1055   3.1 412000 /Applications/Globex Surfer.app/Contents/MacOS/Globex Surfer
        """

    private static let apps = [
        "/Applications/Docker.app": "com.docker.docker",
        "/Applications/Docker.app/Contents/Library/LoginItems/DockerHelper.app": "com.docker.helper",
        "/Applications/Chatter.app": "com.tinyworks.chattermac",
        "/Applications/Chatter.app/Contents/Library/LoginItems/ChatterLauncher.app": "com.tinyworks.launcher",
    ]

    private func text(_ name: String) throws -> String {
        try #require(String(bytes: try Bundle.module.fixture(name, "txt"), encoding: .utf8))
    }

    private func plist(_ value: [String: Any]) throws -> Data {
        try PropertyListSerialization.data(fromPropertyList: value, format: .xml, options: 0)
    }

    private func files() throws -> StubFiles {
        var files: [URL: Data] = [:]

        for line in try text("plists").split(separator: "\n") {
            let columns = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            let url = URL(filePath: columns[0])

            guard !columns[1].isEmpty else {
                files[url] = Data("broken".utf8)
                continue
            }

            var info: [String: Any] = ["Label": columns[1], "ProgramArguments": [columns[2]], "RunAtLoad": true]

            if columns[1] == "com.docker.socket" {
                info["AssociatedBundleIdentifiers"] = ["com.docker.docker"]
            }

            files[url] = try plist(info)
            files[URL(filePath: columns[2])] = Data()
        }

        for (path, id) in Self.apps {
            files[URL(filePath: path).appending(path: "Contents/Info.plist")] = try plist(["CFBundleIdentifier": id])
        }

        var stub = StubFiles(files: files)
        stub.signatures = [
            "/Library/PrivilegedHelperTools/com.docker.vmnetd": .signed("Docker Inc (9BNSXJN65R)"),
            "/Library/Frameworks/ONETHelper.framework/Versions/Current/usr/sbin/onethelper": .unsigned,
        ]

        return stub
    }

    private func findings() throws -> [Finding] {
        let status = LaunchStatus.parse(
            list: try text("launchctl-list"),
            disabled: try text("launchctl-disabled"),
            processes: Self.processes
        )

        return BackgroundFindings(files: try files(), home: Self.home).collect(status: status, system: status)
    }

    private func finding(_ title: String) throws -> Finding {
        try #require(try findings().first { $0.title == title })
    }

    @Test func itemsAreGroupedLikeTheBoard() throws {
        let groups = Dictionary(grouping: try findings(), by: \.group).mapValues(\.count)

        #expect(groups == ["Агенти користувача": 3, "Глобальні агенти й демони": 4, "Об'єкти входу": 1])
        #expect(try findings().allSatisfy { $0.scanner == .background })
    }

    @Test func daemonOfInstalledAppIsRisky() throws {
        let vmnetd = try finding("com.docker.vmnetd")

        #expect(vmnetd.safety == .risky)
        #expect(vmnetd.owner == .apps([Owner.App(name: "Docker", bundleID: "com.docker.docker")]))
        #expect(vmnetd.facts.first?.facts.first?.value == "Docker Inc (9BNSXJN65R)")
    }

    @Test func signatureIsShownOnlyWhenItCanBeRead() throws {
        #expect(try finding("org.opennet.helper").facts.first?.facts.first?.value == "не підписано")
        #expect(try finding("com.docker.socket").facts.first?.facts.first?.value == "невідомо")
    }

    @Test func daemonOwnedByVendorAppIsRisky() throws {
        let vmnetd = try finding("com.docker.vmnetd")

        #expect(vmnetd.state == .running(pid: 412))
        #expect(vmnetd.load?.cpuPercent == 0.4)
        #expect(vmnetd.load?.memoryBytes == Int64(18_624) * 1_024)
        #expect(try finding("org.opennet.client").state == .notLoaded)
    }

    @Test func unreadablePlistIsProtected() throws {
        let keystone = try finding("com.globex.keystone.agent")

        #expect(keystone.safety == .protected)
        #expect(keystone.flags.isEmpty)
    }

    @Test func agentStateComesFromLaunchctl() throws {
        let updater = try finding("com.globex.GlobexUpdater.wake")

        #expect(updater.safety == .review)
        #expect(updater.facts.last?.facts.map(\.value) == ["при вході", "завантажено"])
    }

    @Test func registeredLoginItemOfAppIsShown() throws {
        let helper = try finding("DockerHelper")

        #expect(helper.group == "Об'єкти входу")
        #expect(helper.owner == .apps([Owner.App(name: "Docker", bundleID: "com.docker.docker")]))
        #expect(helper.facts.last?.facts.last?.value == "завантажено")
        #expect(try findings().allSatisfy { $0.title != "ChatterLauncher" })
    }

    @Test func launchctlOutputIsParsed() throws {
        let status = LaunchStatus.parse(list: try text("launchctl-list"), disabled: try text("launchctl-disabled"))

        #expect(status.running["application.com.globex.Surfer.1000.2000"] == 1_055)
        #expect(status.loaded.contains("com.globex.GlobexUpdater.wake"))
        #expect(status.disabled.contains("com.apple.Siri.agent"))
        #expect(status.enabled.contains("sh.brew.redis"))
    }
}
