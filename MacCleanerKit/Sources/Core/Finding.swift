import Foundation

public struct Finding: Identifiable, Codable, Sendable {
    public let id: String
    public let scanner: ScannerID
    public let group: String
    public let title: String
    public let subtitle: String?
    public let category: DiskCategory?
    public let paths: [URL]
    public internal(set) var size: Int64?
    public internal(set) var reclaimable: Int64?
    public let load: Load?
    public let lastChange: Date?
    public let source: Source
    public let signer: String?
    public let state: RunState?
    public let status: String?
    public let summary: String
    public internal(set) var facts: [FactSection]
    public let evidence: [String]
    public let related: [String]
    public let flags: Set<Flag>
    public let owner: Owner?
    public internal(set) var children: [Finding]?
    public let removal: Removal
    public let service: ServiceControl?
    public let attachments: [AttachedItem]
    public let safety: Safety
    public let safetyReason: String

    public init(
        id: String,
        scanner: ScannerID,
        group: String,
        title: String,
        summary: String,
        subtitle: String? = nil,
        category: DiskCategory? = nil,
        paths: [URL] = [],
        size: Int64? = nil,
        reclaimable: Int64? = nil,
        load: Load? = nil,
        lastChange: Date? = nil,
        source: Source = .unknown,
        signer: String? = nil,
        state: RunState? = nil,
        status: String? = nil,
        facts: [FactSection] = [],
        evidence: [String] = [],
        related: [String] = [],
        flags: Set<Flag> = [],
        owner: Owner? = nil,
        children: [Finding]? = nil,
        removal: Removal = .unsupported,
        service: ServiceControl? = nil,
        attachments: [AttachedItem] = [],
        proposal: SafetyProposal? = nil
    ) {
        let verdict = SafetyPolicy.assess(proposal, scanner: scanner, hasEvidence: !evidence.isEmpty)

        self.id = id
        self.scanner = scanner
        self.group = group
        self.title = title
        self.summary = summary
        self.subtitle = subtitle
        self.category = category
        self.paths = paths
        self.size = size
        self.reclaimable = reclaimable
        self.load = load
        self.lastChange = lastChange
        self.source = source
        self.signer = signer
        self.state = state
        self.status = status
        self.facts = facts
        self.evidence = evidence
        self.related = related
        self.flags = flags
        self.owner = owner
        self.children = children
        self.removal = removal
        self.service = service
        self.attachments = attachments
        safety = verdict.level
        safetyReason = verdict.reason
    }
}
