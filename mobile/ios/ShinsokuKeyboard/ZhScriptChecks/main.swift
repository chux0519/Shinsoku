import Foundation

// Host-side checks for ZhScriptConverter (not part of any Xcode target). Run:
//   mobile/ios/ShinsokuKeyboard/ZhScriptChecks/run.sh

var failures = 0
func check(_ condition: Bool, _ name: @autoclosure () -> String) {
    if !condition {
        failures += 1
        if failures <= 20 { print("FAIL \(name())") }
    }
}

func footprintMB() -> Double {
    var info = task_vm_info_data_t()
    var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
    _ = withUnsafeMutablePointer(to: &info) {
        $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
            task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
        }
    }
    return Double(info.phys_footprint) / 1_048_576
}

let data = URL(fileURLWithPath: CommandLine.arguments[1])
let fixtures = URL(fileURLWithPath: CommandLine.arguments[2])
func cases(_ name: String) -> [[String: Any]] {
    let d = try! Data(contentsOf: fixtures.appendingPathComponent(name))
    return (try! JSONSerialization.jsonObject(with: d) as! [String: Any])["cases"] as! [[String: Any]]
}
let parity = cases("parity.json"), pipeline = cases("pipeline.json")

// Budget: the first load in a fresh process (what the keyboard pays on its first Chinese conversion).
let before = footprintMB()
let t0 = Date()
let c = try! ZhScriptConverter(directory: data)
let loadMs = Date().timeIntervalSince(t0) * 1000
_ = c.full("我们周末去台北看视频，软件信息网络打印。", .tw) // touch the pages a dictation touches
let added = footprintMB() - before
print(String(format: "load %.1f ms, footprint +%.2f MB", loadMs, added))
check(loadMs <= 20, "load \(loadMs) ms > 20 ms")
check(added <= 2, "footprint +\(added) MB > 2 MB")

for k in parity {
    let v = ZhScript(rawValue: k["variant"] as! String)!
    let input = k["input"] as! String, expected = k["expected"] as! String
    let got = c.stage(input, v)
    check(got == expected, "parity \(v) \(input) → \(got) ≠ \(expected)")
}
let t1 = Date()
for k in pipeline {
    let t = ZhScript(rawValue: k["target"] as! String)!
    let input = k["input"] as! String, expected = k["expected"] as! String
    let got = (k["mode"] as! String) == "full" ? c.full(input, t) : c.guarded(input, t)
    check(got == expected, "pipeline \(t) \(k["mode"]!) \(input) → \(got) ≠ \(expected)")
}
let chars = pipeline.reduce(0) { $0 + ($1["input"] as! String).count }
print(String(format: "pipeline: %d cases, %d chars in %.0f ms", pipeline.count, chars, Date().timeIntervalSince(t1) * 1000))
check(!ZhScriptConverter.isChinese("会議の資料"), "kana → not Chinese")
check(ZhScriptConverter.isChinese("后来"), "Han → Chinese")

print(failures == 0 ? "ZhScriptChecks: all \(parity.count + pipeline.count) cases pass" : "ZhScriptChecks: \(failures) FAIL")
exit(failures == 0 ? 0 : 1)
