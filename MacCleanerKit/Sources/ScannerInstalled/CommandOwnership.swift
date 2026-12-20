import Core
import Foundation
import Inventory

struct CommandOwnership {
    private static let frameworks = URL(filePath: "/Library/Frameworks")
    private static let homebrewParts = ["Cellar", "Caskroom", "opt", "Homebrew"]

    private let files: any FileReading
    private let owned: Set<[String]>
    private let foreign: [URL]

    init(files: any FileReading, receipts: [PackageReceipt], claimed: [URL]) {
        self.files = files
        owned = Set(receipts.flatMap(\.paths).map(\.components))
        foreign = Homebrew.prefixes.flatMap { prefix in
            files.exists(prefix.appending(path: ".git"))
                ? [prefix]
                : Self.homebrewParts.map { prefix.appending(path: $0) }
        } + claimed + [Self.frameworks]
    }

    func isLoose(_ entry: URL, target: URL) -> Bool {
        files.isExecutable(target)
            && !owned.contains(entry.components)
            && !owned.contains(target.components)
            && !target.components.contains { $0.hasSuffix(".app") || $0 == "node_modules" }
            && !foreign.contains { target.isSameOrInside($0) }
    }
}
