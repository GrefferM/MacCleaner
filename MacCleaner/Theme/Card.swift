import SwiftUI

extension View {
    func card() -> some View {
        background(.bgCard, in: .rect(cornerRadius: Radius.large))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.large)
                    .strokeBorder(.separatorLine)
            }
            .shadow(color: .cardShadow, radius: 1, y: 1)
    }
}
