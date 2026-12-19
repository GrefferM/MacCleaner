import Core
import Foundation

enum AppBundles {
    static func all(files: any FileReading, home: URL) -> [URL] {
        [URL(filePath: "/Applications"), home.appending(path: "Applications")].flatMap { root in
            ((try? files.contents(of: root)) ?? []).flatMap { entry in
                entry.pathExtension == "app"
                    ? [entry]
                    : ((try? files.contents(of: entry)) ?? []).filter { $0.pathExtension == "app" }
            }
        }
    }
}
