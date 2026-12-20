import Core
import Foundation

struct JetBrainsApp: Sendable {
    let name: String
    let bundleID: String
    let dataDirectory: String
    let version: String

    var product: String { JetBrainsApps.product(of: dataDirectory) ?? dataDirectory }
}
