import Core
import Foundation

enum SimulatorDevices {
    static func read(in root: URL, files: any FileReading) -> [SimulatorDevice] {
        ((try? files.contents(of: root)) ?? []).compactMap { url in
            guard let data = try? files.data(at: url.appending(path: "device.plist")),
                let info = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
                let name = info["name"] as? String,
                info["isDeleted"] as? Bool != true
            else { return nil }

            return SimulatorDevice(url: url, name: name, runtime: info["runtime"] as? String ?? "")
        }
    }

    static func system(_ runtime: String) -> String {
        let id = runtime.split(separator: ".").last.map(String.init) ?? runtime
        let parts = id.split(separator: "-")

        guard let platform = parts.first, parts.count > 1 else { return id }

        return "\(platform) \(parts.dropFirst().joined(separator: "."))"
    }

    static func newest(_ runtimes: [String]) -> Set<String> {
        let platforms = Dictionary(grouping: runtimes) { system($0).split(separator: " ").first }

        return Set(platforms.values.compactMap { $0.max { $0.compare($1, options: .numeric) == .orderedAscending } })
    }
}
