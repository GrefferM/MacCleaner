import Core

struct SectionResult: Sendable {
    let findings: [Finding]
    var skipped: String?

    init(_ findings: [Finding], skipped: String? = nil) {
        self.findings = findings
        self.skipped = skipped
    }
}
