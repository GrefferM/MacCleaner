import Core
import Foundation
import Inventory

struct KnownNames {
    private static let systemCommands = ["/bin", "/usr/bin", "/usr/sbin"].map { URL(filePath: $0) }
    private static let minimumAffix = 4
    private static let minimumWord = 3

    private let names: Set<String>

    init(files: any FileReading, home: URL) {
        let apps = AppBundles.all(files: files, home: home).flatMap { app -> [String] in
            let identifier = AppBundles.info(of: app, files: files)?["CFBundleIdentifier"] as? String ?? ""
            let last = identifier.split(separator: ".").last.map(String.init) ?? ""

            return [AppBundles.name(of: app), last, BundleIdentifier.organization(identifier)]
                + BundleIdentifier.words(AppBundles.name(of: app))
        }
        let folders = CommandPlaces.all(files: files, home: home) + Self.systemCommands
        let commands = folders.flatMap { files.children(of: $0) }.map(\.lastPathComponent)
        let brew = Homebrew(files: files)
        let packages = brew.formulas.map(\.name) + brew.casks.map(\.token)

        names = Set((apps + commands + packages).map(Self.flat).filter { !$0.isEmpty })
    }

    func owns(_ name: String) -> Bool {
        let flat = Self.flat(name)

        let words = BundleIdentifier.words(name).filter { $0.count >= Self.minimumWord }

        return names.contains(flat) || words.contains(where: names.contains) || names.contains { known in
            known.count >= Self.minimumAffix && flat.count >= Self.minimumAffix
                && (flat.hasPrefix(known) || flat.hasSuffix(known))
        }
    }

    static func flat(_ name: String) -> String {
        name.lowercased().filter { $0.isLetter || $0.isNumber }
    }
}
