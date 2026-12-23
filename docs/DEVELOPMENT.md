# Розробка

## Середовище

macOS 27, Xcode 27.3, Swift 6, SwiftLint (`brew install swiftlint`). `swift format` входить у Xcode.

## Налаштування збірки

| Налаштування | Значення |
| --- | --- |
| Strict Concurrency Checking | Complete |
| Default Actor Isolation | `MainActor` у застосунку, у пакеті не задано |
| App Sandbox | вимкнено: сканер має читати весь диск |
| User Script Sandboxing | вимкнено, щоб SwiftLint бачив файли |
| Мова розробки | українська |
| Generate String Catalog Symbols | так |

Папки підключені як синхронізовані групи: новий файл потрапляє у збірку без правки проєкту. SwiftLint запускається першою фазою збірки. Порушення безпеки, `!`, `try!` і `as!` ламають її.

## Повний доступ до диска

- Без нього частина папок закрита. Доступ видається один раз і переживає перезбірки, якщо підпис той самий.
- Тримай одну копію застосунку: через однаковий bundle id macOS може видати доступ не тій.
- Знімкові тести доступу не потребують.

## Команди

| Дія | Команда |
| --- | --- |
| Лінт | `swiftlint` |
| Форматування | `swift format --in-place --recursive MacCleaner MacCleanerKit` |
| Тести логіки | `swift test --package-path MacCleanerKit` |
| Тести одного набору | `swift test --package-path MacCleanerKit --filter <Набір>Tests` |
| Знімок одного екрана | `xcodebuild test -scheme MacCleaner -only-testing:"MacCleanerSnapshots/ShellSnapshots/disk()"` |

## Тести

Два види, обидва на Swift Testing.

- **Логіка**, `MacCleanerKit/Tests`: правила безпечності, парсери, розміри, сканери, очищення. Файли й команди замінюють `StubFiles` і `StubRunner` з `TestSupport`. Очищення працює в тимчасовій папці з власним Кошиком.
- **Знімки**, `MacCleanerSnapshots`: рендерять екрани й компоненти в PNG у світлій і темній темах, у папку `snapshots/`. Вона не комітиться. Сайдбар і заливка акцентних кнопок на них не малюються. Картинки для README робить `ReadmeSnapshots` на вигаданих даних.

`RealScanSnapshots` запускає справжні сканери, лише на читання, і пише знахідки в `snapshots/`. Працює, коли задано `TEST_RUNNER_REAL_SCAN=1`.

Один екран, компонент чи функція дорівнює одному `@Test`, щоб запускати лише те, що змінилось.

## Коміти

Conventional Commits англійською: `feat(monitor): show live system load on the desktop`. Один коміт, одна зміна.
