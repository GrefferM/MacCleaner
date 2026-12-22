import Foundation

extension QuickCleanup {
    var title: LocalizedStringResource {
        switch kind {
        case .everything: .menuCleanSafe(size: size.fileSize)
        case let .category(category):
            .menuCleanCategory(category: String(localized: category.title), size: size.fileSize)
        case .dockerCache: .menuCleanDocker(size: size.fileSize)
        }
    }

    var symbol: String {
        switch kind {
        case .everything: "sparkles"
        case .category: "folder"
        case .dockerCache: "shippingbox"
        }
    }
}
