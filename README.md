# Mac Cleaner

[![CI](https://github.com/GrefferM/MacCleaner/actions/workflows/ci.yml/badge.svg)](https://github.com/GrefferM/MacCleaner/actions/workflows/ci.yml)
[![license](https://img.shields.io/badge/license-Apache--2.0-green)](LICENSE)
[![version](https://img.shields.io/github/v/release/GrefferM/MacCleaner?label=version)](https://github.com/GrefferM/MacCleaner/releases)

A macOS app that shows what fills a developer's Mac and helps to clear it. It knows the tools ordinary cleaners miss: Docker, node_modules, JetBrains IDEs, Xcode, Homebrew, npm, pip, uv, Go and AI agents. Every finding says what it is, where it came from, how much it weighs and how safe it is to touch.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/overview-dark.png">
  <img src="docs/images/overview-light.png" alt="Overview: how much space can be freed and what fills the disk">
</picture>

The interface is in Ukrainian. The data in the pictures is made up.

## What it does

| Screen | What it shows |
| --- | --- |
| Disk | Caches, Docker, node_modules, IDE versions, Xcode simulators, AI agents, large files |
| Installed | Apps, packages of every manager, and tools installed around them |
| Leftovers | Data of removed apps, broken links, orphaned configs, duplicate apps |
| Background | Login items, launch agents and daemons: who put them there and whether they run |
| Memory | Who holds RAM, helpers counted with their app |
| System | Siri, Apple Intelligence, Spotlight, analytics, compared with what really runs |
| Report | Every finding in one table, exported to Markdown or JSON |
| History | What was cleaned, with a way back |

![Disk: findings by category and the selected one explained](docs/images/disk.png)

### Desktop monitor

CPU, memory, disk and the apps that load the Mac most, refreshed every second. It snaps to the grid of the system widgets. Quick actions live in the menu bar.

<p align="center">
  <img src="docs/images/monitor.png" width="400" alt="Desktop monitor with CPU, memory and disk load">
</p>

## Safety

- Scanning only reads: scanners reach the disk through a protocol that has no way to write.
- Every finding is rated Safe, Review, Risky or Protected. Anything unknown or owned by the system is Protected.
- Nothing is removed without a confirmed list of exact paths and commands.
- Files go to the Trash, launch agents are switched off rather than erased. Commands that cannot be undone are shown apart, with their exact text.
- Each action is written to a journal first, and each path is checked again right before it moves.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/cleanup-dark.png">
  <img src="docs/images/cleanup-light.png" alt="Confirmation: what exactly goes to the Trash">
</picture>

## Built with

Swift 6 with strict concurrency, SwiftUI and AppKit, Swift Testing, SwiftLint. No third-party dependencies.

## How it is laid out

- `MacCleaner` - the app: screens, state, components, theme.
- `MacCleanerKit` - a local package with all the logic: `Core`, `Inventory`, six independent scanners, `Cleanup`, `Storage` and `Monitor`.
- `MacCleanerSnapshots` - tests that render the screens to images.
- `.github/workflows` - `ci.yml` runs SwiftLint, logic tests and a build on every push to `main` and every pull request; `release.yml` builds the installer and attaches it to a release.

The documents are in Ukrainian:

- [ARCHITECTURE.md](docs/ARCHITECTURE.md) - modules, dependencies, scanners, state.
- [SAFETY.md](docs/SAFETY.md) - safety levels, checks and every command the app may run.
- [CONVENTIONS.md](docs/CONVENTIONS.md) - how the code is written.
- [DESIGN.md](docs/DESIGN.md) - tokens, components, motion.
- [DEVELOPMENT.md](docs/DEVELOPMENT.md) - build settings, signing, tests.

## Installing it

macOS 27 on Apple silicon.

1. Download `MacCleaner-<version>.dmg` from [Releases](https://github.com/GrefferM/MacCleaner/releases) and drag Mac Cleaner to Applications.
2. The app is not notarized by Apple, so macOS blocks the first launch. Allow it in System Settings → Privacy & Security → Open Anyway.
3. For a full scan give it Full Disk Access in the same section. After an update macOS may ask for it again.

GitHub Actions builds the installer from the code of the release.

## Building it

macOS 27, Xcode 27 and SwiftLint (`brew install swiftlint`).

```sh
git clone https://github.com/GrefferM/MacCleaner.git
cd MacCleaner
echo "DEVELOPMENT_TEAM = <your Apple team id>" > Config/Signing.local.xcconfig
open MacCleaner.xcodeproj
```

Run the `MacCleaner` scheme.

```sh
swift test --package-path MacCleanerKit
```

## Licence

Copyright © 2026 Mykhailo Biloshkurskyi. Licensed under the Apache License, Version 2.0 - see [LICENSE](LICENSE) and [NOTICE](NOTICE).
