import Core

enum Screen: Hashable, CaseIterable {
    case overview
    case disk
    case installed
    case leftovers
    case background
    case system
    case report

    static let scanners: [Screen] = [.disk, .installed, .leftovers, .background, .system]

    var title: String {
        switch self {
        case .overview: "Огляд"
        case .disk: "Диск"
        case .installed: "Встановлене"
        case .leftovers: "Залишки"
        case .background: "Фон"
        case .system: "Система"
        case .report: "Звіт"
        }
    }

    var symbol: String {
        switch self {
        case .overview: "gauge.medium"
        case .disk: "internaldrive"
        case .installed: "shippingbox"
        case .leftovers: "archivebox"
        case .background: "bolt"
        case .system: "slider.horizontal.3"
        case .report: "doc.text"
        }
    }

    var summary: String {
        switch self {
        case .overview: "Підсумок усіх сканерів: що забрало місце і що вантажить Mac."
        case .disk: "Куди пішло місце: кеші, Docker, node_modules, IDE, моделі, Xcode."
        case .installed: "Програми й пакети з усіх джерел, окремо все, що встановлено повз менеджери."
        case .leftovers: "Сліди видалених програм, биті симлінки й осиротілі конфіги."
        case .background: "Автозапуск, launch-агенти й демони: хто їх поставив і чи вони ще потрібні."
        case .system: "Siri, Apple Intelligence, Spotlight, аналітика та інші налаштування, що вантажать Mac."
        case .report: "Усі знахідки з усіх сканерів в одній таблиці з фільтрами й експортом."
        }
    }

    var scanTitle: String {
        switch self {
        case .overview, .report: "Сканувати все"
        case .disk, .installed, .leftovers, .background, .system: "Сканувати"
        }
    }

    var hasInspector: Bool {
        switch self {
        case .overview, .system: false
        case .disk, .installed, .leftovers, .background, .report: true
        }
    }

    var scannerIDs: [ScannerID] {
        switch self {
        case .overview, .report: ScannerID.allCases
        case .disk: [.disk]
        case .installed: [.installed]
        case .leftovers: [.leftovers]
        case .background: [.background]
        case .system: [.system]
        }
    }

    var needsFullDiskAccess: Bool {
        switch self {
        case .disk, .installed, .leftovers, .background: true
        case .overview, .system, .report: false
        }
    }
}
