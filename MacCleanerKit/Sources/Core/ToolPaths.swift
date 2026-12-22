import Foundation

enum ToolPaths {
    static let binRoots = ["/opt/homebrew/bin", "/usr/local/bin"]
    static let docker = inBinRoots("docker") + ["/Applications/Docker.app/Contents/Resources/bin/docker"]

    static let xcrun = ["/usr/bin/xcrun"]

    static func inBinRoots(_ name: String) -> [String] { binRoots.map { "\($0)/\(name)" } }
}
