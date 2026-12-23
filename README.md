# Mac Cleaner

Застосунок для macOS, який показує, що забиває Mac розробника, і допомагає це прибрати. Знає сучасні інструменти: Docker, node_modules, JetBrains, Xcode, Homebrew, npm, pip, uv, Go, ШІ-агентів.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/overview-dark.png">
  <img src="docs/images/overview-light.png" alt="Огляд: скільки місця можна звільнити й чим зайнятий диск">
</picture>

## Що вміє

| Екран | Що показує |
| --- | --- |
| Диск | Кеші, Docker, node_modules, версії IDE, симулятори Xcode, ШІ-агенти, великі файли |
| Встановлене | Програми, пакети менеджерів і все, що ставилось повз них |
| Залишки | Дані видалених програм, биті посилання, осиротілі конфіги, дублікати |
| Фон | Автозапуск, launch-агенти й демони |
| Пам'ять | Хто тримає оперативну пам'ять, разом із помічниками |
| Система | Siri, Apple Intelligence, Spotlight, аналітика |
| Звіт, Історія | Усі знахідки з експортом у Markdown і JSON; що прибрано й повернення назад |

Кожен рядок пояснює, що це, звідки взялось і чи безпечно чіпати.

![Диск: знахідки за категоріями й пояснення вибраної](docs/images/disk.png)

### Віджет на робочому столі

Процесор, пам'ять, диск і програми, що навантажують найбільше. Оновлюється щосекунди й стає в сітку системних віджетів. Швидкі дії є в рядку меню.

<p align="center">
  <img src="docs/images/monitor.png" width="400" alt="Віджет: навантаження процесора, пам'яті й диска">
</p>

## Безпека

- Сканування лише читає.
- Кожна знахідка має рівень: «Безпечно», «Перевір», «Ризиковано», «Не чіпати». Невідоме й системне типово не чіпається.
- Перед дією видно точний список, і вона чекає підтвердження.
- Файли йдуть у Кошик, агенти вимикаються, а не стираються. Незворотні команди показано окремо.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/cleanup-dark.png">
  <img src="docs/images/cleanup-light.png" alt="Підтвердження: що саме піде в Кошик">
</picture>

Як це забезпечено в коді: [docs/SAFETY.md](docs/SAFETY.md).

## Збірка

Потрібні macOS 27, Xcode 27.3 і SwiftLint (`brew install swiftlint`).

```sh
git clone https://github.com/GrefferM/Mac-Cleaner.git
cd Mac-Cleaner
open MacCleaner.xcodeproj
```

Створи `Config/Signing.local.xcconfig` з рядком `DEVELOPMENT_TEAM = <твоя команда Apple>` і запусти. Файл не потрапляє в git. Щоб сканер бачив усе, дай застосунку «Повний доступ до диска» в Системних параметрах.

Тести логіки: `swift test --package-path MacCleanerKit`.

## Будова

Застосунок на SwiftUI тонкий, уся логіка в локальному пакеті `MacCleanerKit`: спільне ядро, шість незалежних сканерів, очищення, монітор.

| Документ | Про що |
| --- | --- |
| [ARCHITECTURE](docs/ARCHITECTURE.md) | Модулі, залежності, сканери, стан |
| [SAFETY](docs/SAFETY.md) | Рівні, перевірки, дозволені команди |
| [CONVENTIONS](docs/CONVENTIONS.md) | Правила коду |
| [DESIGN](docs/DESIGN.md) | Токени, компоненти, рух |
| [DEVELOPMENT](docs/DEVELOPMENT.md) | Налаштування збірки, підпис, тести |

## Ліцензія

Copyright 2026 Mykhailo Biloshkurskyi.

Ліцензія Apache 2.0, див. [LICENSE](LICENSE).
