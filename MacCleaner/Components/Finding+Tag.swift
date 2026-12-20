import Core
import SwiftUI

extension Finding {
    var tag: LocalizedStringResource? {
        if flags.contains(.ownerMissing), scanner != .leftovers {
            return .tagLeftover
        }

        return flags.contains(.unused) ? .tagUnused : nil
    }
}
