import Core
import Foundation

public struct Homebrew: Sendable {
    public static let prefixes = [URL(filePath: "/opt/homebrew"), URL(filePath: "/usr/local")]

    public let formulas: [BrewFormula]
    public let casks: [BrewCask]

    public init(files: any FileReading, prefixes: [URL] = Self.prefixes) {
        formulas = prefixes.flatMap { prefix in
            Self.children(prefix.appending(path: "Cellar"), files).compactMap { BrewFormula.read($0, files: files) }
        }

        casks = prefixes.flatMap { prefix in
            Self.children(prefix.appending(path: "Caskroom"), files).compactMap { BrewCask.read($0, files: files) }
        }
    }

    public func users(of formula: BrewFormula) -> [String] {
        let formulas = formulas.filter {
            $0.isOnRequest && $0.cellar == formula.cellar && closure(of: $0).contains(formula.name)
        }

        return formulas.map(\.name) + casks.filter { $0.dependencies.contains(formula.name) }.map(\.token)
    }

    private func closure(of formula: BrewFormula) -> Set<String> {
        var seen: Set<String> = []
        var pending = formula.dependencies

        while let name = pending.popLast() {
            guard seen.insert(name).inserted else { continue }

            pending += formulas.first { $0.name == name && $0.cellar == formula.cellar }?.dependencies ?? []
        }

        return seen
    }

    static func children(_ url: URL, _ files: any FileReading) -> [URL] {
        ((try? files.contents(of: url)) ?? [])
            .filter { !$0.lastPathComponent.hasPrefix(".") }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    static func receipt(_ url: URL, _ files: any FileReading) -> [String: Any]? {
        (try? files.data(at: url)).flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
    }

    static func date(_ receipt: [String: Any]?) -> Date? {
        (receipt?["time"] as? Double).map { Date(timeIntervalSince1970: $0) }
    }
}
