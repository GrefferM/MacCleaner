import Core
import Foundation
@testable import ScannerSystem
import Testing
import TestSupport

struct SystemFindingsTests {
    private static let home = URL(filePath: "/Users/developer")

    private static let processes = """
          612   0.3  81920 /System/Library/PrivateFrameworks/AssistantServices.framework/assistantd
          700   0,0  40960 /usr/libexec/photoanalysisd
          801  12.5 204800 /System/Library/Frameworks/Metadata.framework/mds_stores
          802   1.0  20480 /System/Library/Frameworks/Metadata.framework/mdworker_shared
          900   0.1  10240 /usr/libexec/analyticsd
        """

    private func plist(_ values: [String: Any]) throws -> Data {
        try PropertyListSerialization.data(fromPropertyList: values, format: .xml, options: 0)
    }

    private func findings() async throws -> [Finding] {
        let models = URL(filePath: "/System/Library/AssetsV2/com_apple_MobileAsset_UAF_FM_GenerativeModels")
        let files = StubFiles(
            sizes: [models: 4_000_000_000],
            files: [
                Self.home.appending(path: "Library/Preferences/com.apple.assistant.support.plist"):
                    try plist(["Assistant Enabled": false]),
                URL(filePath: "/Library/Application Support/CrashReporter/DiagnosticMessagesHistory.plist"):
                    try plist(["AutoSubmit": false, "ThirdPartyDataSubmit": false]),
            ]
        )
        let snapshot = SystemSnapshot(
            files: files,
            home: Self.home,
            processes: RunningProcess.parse(Self.processes),
            spotlight: "/:\n\tIndexing enabled. \n"
        )

        return try await SystemFindings(files: files).collect(snapshot)
    }

    private func finding(_ id: String) async throws -> Finding {
        try #require(try await findings().first { $0.id == "system.\(id)" })
    }

    @Test func siriOffWithRunningServicesIsMismatch() async throws {
        let siri = try await finding("siri")

        #expect(siri.status == "Вимкнено")
        #expect(siri.flags == [.runningDespiteDisabled])
        #expect(siri.safety == .review)
        #expect(siri.evidence.count == 1)
    }

    @Test func spotlightIndexingLoadsTheMac() async throws {
        let spotlight = try await finding("spotlight")

        #expect(spotlight.status == "Індексує")
        #expect(spotlight.group == "Вантажать Mac")
        #expect(spotlight.load?.cpuPercent == 13.5)
    }

    @Test func modelsOnDiskAreCounted() async throws {
        let intelligence = try await finding("intelligence")

        #expect(intelligence.size == 4_000_000_000)
        #expect(intelligence.safety == .review)
    }

    @Test func quietSettingsAreNormal() async throws {
        #expect(try await finding("analytics").safety == .safe)
        #expect(try await finding("media-analysis").group == "У нормі")
        #expect(try await findings().count == 7)
    }
}
