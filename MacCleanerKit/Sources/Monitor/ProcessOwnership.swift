import Darwin

public enum ProcessOwnership {
    private typealias Lookup = @convention(c) (pid_t) -> pid_t

    private static let lookup: Lookup? = {
        let handle = UnsafeMutableRawPointer(bitPattern: -2)

        return dlsym(handle, "responsibility_get_pid_responsible_for_pid").map { unsafeBitCast($0, to: Lookup.self) }
    }()

    public static func responsible(for pid: Int) -> Int? {
        guard let owner = lookup?(pid_t(pid)), owner > 0 else { return nil }

        return Int(owner)
    }
}
