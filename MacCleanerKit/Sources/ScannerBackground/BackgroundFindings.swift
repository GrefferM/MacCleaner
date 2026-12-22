import Core
import Foundation

struct BackgroundFindings: Sendable {
    private struct App {
        let url: URL
        let name: String
        let bundleID: String
    }

    private static let applePrefix = "com.apple."

    let files: any FileReading
    let home: URL

    func collect(status: LaunchStatus, system: LaunchStatus) -> [Finding] {
        let apps = installedApps()
        let byID = Dictionary(apps.map { ($0.bundleID, $0) }) { first, _ in first }

        let plists = plists()
            .filter { !$0.name.hasPrefix(Self.applePrefix) }
            .map { plistFinding($0, status: $0.scope == .daemon ? system : status, apps: byID) }

        return loginItems(of: apps, status: status) + plists
    }

    private func plists() -> [LaunchPlist] {
        let roots: [(URL, LaunchPlist.Scope)] = [
            (home.appending(path: "Library/LaunchAgents"), .userAgent),
            (URL(filePath: "/Library/LaunchAgents"), .globalAgent),
            (URL(filePath: "/Library/LaunchDaemons"), .daemon),
        ]

        return roots.flatMap { root, scope in
            ((try? files.contents(of: root)) ?? [])
                .filter { $0.pathExtension == "plist" }
                .sorted { $0.lastPathComponent < $1.lastPathComponent }
                .map { LaunchPlist.read($0, scope: scope, files: files) }
        }
    }

    private func installedApps() -> [App] {
        AppBundles.all(files: files, home: home).compactMap(app)
    }

    private func app(_ url: URL) -> App? {
        guard let id = AppBundles.info(of: url, files: files)?["CFBundleIdentifier"] as? String else { return nil }

        return App(url: url, name: AppBundles.name(of: url), bundleID: id)
    }

    private func plistFinding(_ plist: LaunchPlist, status: LaunchStatus, apps: [String: App]) -> Finding {
        let program = plist.program.map { URL(filePath: $0) }
        let hasProgram = program.map(files.exists) ?? false
        let signer = signer(program, exists: hasProgram)
        let state = status.state(of: plist.name, program: plist.program)
        let load = status.load(of: state, program: plist.program)
        let enclosing = program.flatMap(AppBundles.enclosing).flatMap(app)
        let associated = plist.bundleIDs.lazy.compactMap { apps[$0] }.first
        let owner = enclosing ?? associated ?? vendorApp(plist.name, apps: apps)
        let isMissing = plist.isReadable && (!hasProgram || owner.map { isTrashed($0.url) } == true)

        return Finding(
            id: "background.plist.\(plist.url.path(percentEncoded: false))",
            scanner: .background,
            group: String(localized: plist.scope == .userAgent ? .backgroundUserAgents : .backgroundGlobal),
            title: plist.name,
            summary: String(localized: summary(plist)),
            paths: [plist.url],
            load: load,
            signer: signer,
            state: state,
            facts: [
                FactSection(
                    .backgroundFactsOrigin,
                    [
                        Fact(.backgroundFactDeveloper, signer),
                        Fact(.backgroundFactProgram, program.map { $0.tildePath(home: home) } ?? "—"),
                    ]
                ),
                FactSection(
                    .backgroundFactsLoad,
                    [
                        Fact(.backgroundFactStarts, String(localized: schedule(plist))),
                        Fact(.backgroundFactState, Self.text(state)),
                    ] + Self.loadFacts(load)
                ),
            ],
            flags: isMissing ? [.ownerMissing] : [],
            owner: isMissing ? .missingApp(owner?.name ?? plist.name) : owner.map(Self.owner),
            removal: removal(plist, isMissing: isMissing),
            service: service(plist),
            proposal: proposal(plist, isMissing: isMissing, owner: owner)
        )
    }

    private func loginItems(of apps: [App], status: LaunchStatus) -> [Finding] {
        apps.filter { !$0.bundleID.hasPrefix(Self.applePrefix) }.flatMap { parent in
            ((try? files.contents(of: parent.url.appending(path: "Contents/Library/LoginItems"))) ?? [])
                .filter { $0.pathExtension == "app" }
                .compactMap(app)
                .filter { status.isRegistered($0.bundleID) }
                .map { loginFinding($0, parent: parent, status: status) }
        }
    }

    private func loginFinding(_ item: App, parent: App, status: LaunchStatus) -> Finding {
        let signer = signer(item.url, exists: true)
        let state = status.state(of: item.bundleID)

        return Finding(
            id: "background.login.\(item.bundleID)",
            scanner: .background,
            group: String(localized: .backgroundLogin),
            title: item.name,
            summary: String(localized: .backgroundLoginItemSummary(app: parent.name)),
            paths: [parent.url],
            signer: signer,
            state: state,
            facts: [
                FactSection(
                    .backgroundFactsOrigin,
                    [
                        Fact(.backgroundFactDeveloper, signer),
                        Fact(.backgroundFactProgram, parent.url.tildePath(home: home)),
                    ]
                ),
                FactSection(
                    .backgroundFactsLoad,
                    [
                        Fact(.backgroundFactStarts, String(localized: .backgroundStartsAtLogin)),
                        Fact(.backgroundFactState, Self.text(state)),
                    ]
                ),
            ],
            owner: Self.owner(parent),
            removal: .blocked(String(localized: .backgroundLoginRemoval)),
            service: .loginItem,
            proposal: SafetyProposal(.review, because: .backgroundLoginSafety)
        )
    }

    private func vendorApp(_ label: String, apps: [String: App]) -> App? {
        let parts = label.lowercased().split(separator: ".")

        guard parts.count >= 3 else { return nil }

        let vendor = parts.prefix(2).joined(separator: ".") + "."

        return apps.keys.sorted().first { $0.lowercased().hasPrefix(vendor) }.flatMap { apps[$0] }
    }

    private static func loadFacts(_ load: Load?) -> [Fact] {
        guard let load else { return [] }

        let percent = FloatingPointFormatStyle<Double>.Percent.percent.precision(.fractionLength(1))
        let cpu = load.cpuPercent.map { Fact(.backgroundFactCpu, ($0 / 100).formatted(percent)) }
        let memory = load.memoryBytes.map { Fact(.backgroundFactMemory, $0.formatted(.byteCount(style: .memory))) }

        return [cpu, memory].compactMap(\.self)
    }

    private static func owner(_ app: App) -> Owner {
        .apps([Owner.App(name: app.name, bundleID: app.bundleID)])
    }

    private func service(_ plist: LaunchPlist) -> ServiceControl? {
        guard let label = plist.label else { return nil }

        return switch plist.scope {
        case .userAgent, .globalAgent:
            LaunchService(label: label, plist: plist.url, domain: .user).map(ServiceControl.agent)
        case .daemon:
            LaunchService(label: label, plist: plist.url, domain: .system).map(ServiceControl.daemon)
        }
    }

    private func removal(_ plist: LaunchPlist, isMissing: Bool) -> Removal {
        guard isMissing else { return .blocked(String(localized: .backgroundSwitchInstead)) }

        return plist.scope == .userAgent ? .trash : .blocked(String(localized: .backgroundSharedFolder))
    }

    private func proposal(_ plist: LaunchPlist, isMissing: Bool, owner: App?) -> SafetyProposal {
        guard plist.isReadable else { return SafetyProposal(.protected, because: .backgroundUnreadableSafety) }

        if isMissing {
            return SafetyProposal(.review, because: .backgroundMissingSafety)
        }

        if plist.scope == .daemon, let owner {
            return SafetyProposal(.risky, because: .backgroundDaemonSafety(app: owner.name))
        }

        return SafetyProposal(.review, because: .backgroundAgentSafety)
    }

    private func summary(_ plist: LaunchPlist) -> LocalizedStringResource {
        guard plist.isReadable else { return .backgroundUnreadableSummary }

        return plist.scope == .daemon ? .backgroundDaemonSummary : .backgroundAgentSummary
    }

    private func schedule(_ plist: LaunchPlist) -> LocalizedStringResource {
        if plist.keepsAlive {
            return .backgroundStartsAlways
        }

        if plist.runsAtLoad {
            return plist.scope == .daemon ? .backgroundStartsAtBoot : .backgroundStartsAtLogin
        }

        return plist.isScheduled ? .backgroundStartsScheduled : .backgroundStartsOnDemand
    }

    private static func text(_ state: RunState) -> String {
        switch state {
        case let .running(pid): String(localized: .backgroundStateRunning(pid: pid))
        case .loaded: String(localized: .backgroundStateLoaded)
        case .enabled: String(localized: .backgroundStateEnabled)
        case .disabled: String(localized: .backgroundStateDisabled)
        case .notLoaded: String(localized: .backgroundStateUnknown)
        }
    }

    private func signer(_ program: URL?, exists: Bool) -> String {
        switch program.flatMap({ exists ? files.signature(of: $0) : nil }) {
        case let .signed(name): name
        case .unsigned: String(localized: .backgroundUnsigned)
        case nil: String(localized: .backgroundUnknown)
        }
    }

    private func isTrashed(_ url: URL) -> Bool {
        url.components.contains(".Trash")
    }
}
