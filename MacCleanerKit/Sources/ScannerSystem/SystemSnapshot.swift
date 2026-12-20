import Core
import Foundation

struct SystemSnapshot: Sendable {
    let files: any FileReading
    let home: URL
    let processes: [RunningProcess]
    let spotlight: String

    func preference(_ path: String, _ key: String) -> Any? {
        let url = path.hasPrefix("/") ? URL(filePath: path) : home.appending(path: path)

        guard let data = try? files.data(at: url),
            let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        else { return nil }

        return plist[key]
    }

    func isOn(_ path: String, _ key: String) -> Bool? {
        (preference(path, key) as? NSNumber).map(\.boolValue)
    }
}
