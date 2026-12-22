import Darwin
import Foundation

enum HostStatistics {
    private static let host = mach_host_self()

    static func ticks() -> ProcessorTicks? {
        var info = host_cpu_load_info()
        var count = size(of: host_cpu_load_info.self)

        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(host, HOST_CPU_LOAD_INFO, $0, &count)
            }
        }

        guard result == KERN_SUCCESS else { return nil }

        let ticks = info.cpu_ticks

        return ProcessorTicks(busy: UInt64(ticks.0) + UInt64(ticks.1) + UInt64(ticks.3), idle: UInt64(ticks.2))
    }

    static func memory() -> MemoryUsage? {
        var info = vm_statistics64()
        var count = size(of: vm_statistics64.self)

        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(host, HOST_VM_INFO64, $0, &count)
            }
        }

        guard result == KERN_SUCCESS else { return nil }

        let apps = Int64(info.internal_page_count) - Int64(info.purgeable_count)
        let pages = apps + Int64(info.wire_count) + Int64(info.compressor_page_count)

        return MemoryUsage(
            used: pages * Int64(getpagesize()),
            total: Int64(ProcessInfo.processInfo.physicalMemory)
        )
    }

    private static func size<T>(of type: T.Type) -> mach_msg_type_number_t {
        mach_msg_type_number_t(MemoryLayout<T>.stride / MemoryLayout<integer_t>.stride)
    }
}
