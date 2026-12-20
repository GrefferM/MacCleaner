import Core
import Foundation
import Testing

struct URLPathsTests {
    private let home = URL(filePath: "/Users/test")

    @Test func insideNeedsAStrictDescendant() {
        #expect(URL(filePath: "/Users/test/.npm").isInside(home))
        #expect(!home.isInside(home))
        #expect(!URL(filePath: "/Users/testing").isInside(home))
        #expect(URL(filePath: "/Users/test/").isSameOrInside(home))
    }

    @Test func tildePathShortensHome() {
        #expect(URL(filePath: "/Users/test/Documents/shop").tildePath(home: home) == "~/Documents/shop")
        #expect(URL(filePath: "/opt/homebrew").tildePath(home: home) == "/opt/homebrew")
        #expect(URL(filePath: "/Applications/Docker.app/").tildePath(home: home) == "/Applications/Docker.app")
    }
}
