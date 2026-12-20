import Foundation

extension FileReading {
    public func children(of url: URL, includingHidden: Bool = false) -> [URL] {
        ((try? contents(of: url)) ?? [])
            .filter { includingHidden || !$0.lastPathComponent.hasPrefix(".") }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }
}
