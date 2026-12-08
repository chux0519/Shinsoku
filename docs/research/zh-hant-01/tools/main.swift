import Foundation
func footprint() -> Double {
    var info = task_vm_info_data_t(); var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
    _ = withUnsafeMutablePointer(to: &info) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count) } }
    return Double(info.phys_footprint) / 1_048_576
}
let before = footprint(); let t0 = Date()
let c = try! ZhConverter(dir: CommandLine.arguments[1])
let loadMs = Date().timeIntervalSince(t0) * 1000; let after = footprint()
FileHandle.standardError.write(String(format: "load %.0f ms, footprint %.1f -> %.1f MB (+%.1f)\n", loadMs, before, after, after - before).data(using: .utf8)!)
var lines: [String] = []
while let l = readLine() { lines.append(l) }
let t1 = Date(); let out = lines.map { c.convert($0) }
FileHandle.standardError.write(String(format: "convert %d lines (%d chars) %.1f ms\n", lines.count, lines.reduce(0) { $0 + $1.count }, Date().timeIntervalSince(t1) * 1000).data(using: .utf8)!)
print(out.joined(separator: "\n"))
