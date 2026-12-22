import Core
import Foundation
import Testing

struct CleanupCommandTests {
    private let brew = URL(filePath: "/opt/homebrew")

    private func package(_ name: String) throws -> ToolPackage {
        try #require(ToolPackage(name: name, folder: URL(filePath: "/folder")))
    }

    @Test func showsExactCommands() throws {
        let nvm = URL(filePath: "/Users/test/.nvm/versions/node/v24.0.0")
        let python = URL(filePath: "/opt/homebrew/bin/python3.12")

        let commands: [CleanupCommand] = [
            .brewFormula(try package("openssl@3"), prefix: brew, isMultiVersion: false),
            .brewFormula(try package("x86_64-demo-gcc"), prefix: brew, isMultiVersion: true),
            .brewCask(try package("opendesk"), prefix: brew),
            .npmPackage(try package("@angular/cli"), prefix: nvm),
            .pipPackage(try package("black"), pythons: [python], isUser: true),
            .pipPackage(try package("black"), pythons: [python], isUser: false),
            .uvTool(try package("ruff")),
        ]

        #expect(commands.map(\.commandLine) == [
            "brew uninstall --formula openssl@3",
            "brew uninstall --formula --force x86_64-demo-gcc",
            "brew uninstall --cask opendesk",
            "npm uninstall --global --prefix /Users/test/.nvm/versions/node/v24.0.0 @angular/cli",
            "python3.12 -m pip uninstall --yes black",
            "python3.12 -s -m pip uninstall --yes black",
            "uv tool uninstall ruff",
        ])
    }

    @Test func packageNameCannotBecomeAnOptionOrPath() {
        for name in ["--all", "-g", "", "a b", "../x", "a/b", "@/x", "@a/../b", "a;b"] {
            #expect(ToolPackage(name: name, folder: URL(filePath: "/folder")) == nil, "\(name)")
        }
    }
}
