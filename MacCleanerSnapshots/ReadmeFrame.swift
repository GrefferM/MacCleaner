import SwiftUI

struct ReadmeFrame<Content: View>: View {
    let content: Content

    static var margin: CGFloat { 48 }

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .compositingGroup()
            .clipShape(.rect(cornerRadius: 16))
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(.gray.opacity(0.35), lineWidth: 0.5)
            }
            .compositingGroup()
            .shadow(color: .black.opacity(0.28), radius: 22, y: 12)
            .padding(Self.margin)
    }
}
