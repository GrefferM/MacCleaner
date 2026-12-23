import Darwin

public enum Footprint {
    public static func bytes(of pid: Int) -> Int64? {
        var info = rusage_info_v4()

        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
                proc_pid_rusage(Int32(pid), RUSAGE_INFO_V4, $0)
            }
        }

        return result == 0 ? Int64(info.ri_phys_footprint) : nil
    }
}
