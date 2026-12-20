import SwiftUI

extension AnyTransition {
    static var grow: AnyTransition {
        .modifier(active: GrowTransition(scale: 0), identity: GrowTransition(scale: 1))
    }
}
