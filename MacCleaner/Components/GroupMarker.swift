import Core
import SwiftUI

struct GroupMarker: View {
    let group: FindingGroup

    private static let size: CGFloat = 8
    private static let radius: CGFloat = 2

    var body: some View {
        if let symbol = group.symbol {
            Image(systemName: symbol)
                .font(.detail)
                .tone(group.color)
                .frame(width: Self.size)
        } else {
            RoundedRectangle(cornerRadius: Self.radius)
                .fill(group.color)
                .frame(width: Self.size, height: Self.size)
        }
    }
}
