import Core
import SwiftUI

extension Sequence<FindingGroup> {
    var byReclaimable: [FindingGroup] { sorted { $0.rank > $1.rank } }
}
