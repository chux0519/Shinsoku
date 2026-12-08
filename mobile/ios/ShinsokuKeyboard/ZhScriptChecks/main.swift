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
// Z1 live preview: the mapper on absolute states, and the backend decorator on the provider's delta events with a
// session-like accumulation (final appends and clears pending, partial replaces pending; KeyboardDictationSession).
final class ScriptedBackend: KeyboardDictationBackend {
    var onEvent: ((KeyboardRecognitionEvent) -> Void)?
    func startRecognition(onEvent: @escaping (KeyboardRecognitionEvent) -> Void) { self.onEvent = onEvent }
    func sendAudio(_ pcm16k: Data) {}
    func finishRecognition() {}
    func cancelRecognition() {}
    func polish(_ text: String, completion: @escaping (Result<String, Error>) -> Void) { completion(.success(text)) }
}
let live = cases("live.json")
for k in live {
    let target = ZhScript(rawValue: k["target"] as! String)!
    let steps = k["steps"] as! [[String: String]]
    let m = ZhLiveMapper(converter: c, target: target)
    var previous = ""
    for st in steps {
        let (shown, pending) = m.map(st["committed"]!, st["pending"]!)
        check(shown == st["shown_committed"]! && pending == st["shown_pending"]!,
              "live \(target) \(st["committed"]!)|\(st["pending"]!) → \(shown)|\(pending)")
        check(shown.hasPrefix(previous), "L1 \(shown)")
        previous = shown
    }
    check(m.finalText(steps.last!["committed"]!) == k["final"] as! String, "live final \(k["final"]!)")

    // Decorator: the provider sends deltas.
    let inner = ScriptedBackend()
    let backend = ZhScriptBackend(inner: inner, converter: c, target: target)
    var committed = "", pending = "", lastCommitted = ""
    backend.startRecognition { event in
        switch event {
        case .partial(let w): pending = w
        case .final(let w): committed += w; pending = ""
        default: break
        }
    }
    var rawCommitted = ""
    for st in steps {
        let next = st["committed"]!
        if next != rawCommitted {
            inner.onEvent?(.final(String(next.dropFirst(rawCommitted.count))))
            rawCommitted = next
        }
        if !st["pending"]!.isEmpty || next == rawCommitted { inner.onEvent?(.partial(st["pending"]!)) }
        check(committed == st["shown_committed"]! && pending == st["shown_pending"]!,
              "backend \(target) \(next)|\(st["pending"]!) → \(committed)|\(pending)")
        check(committed.hasPrefix(lastCommitted), "backend L1")
        lastCommitted = committed
    }
    check(committed + pending == k["final"] as! String, "backend delivers final \(k["final"]!)")
}
check(ZhScriptBackend.wrap(ScriptedBackend(), chineseOutput: "", converter: c) is ScriptedBackend,
      "As recognized: backend not wrapped")
check(ZhScriptBackend.guarded("软件", chineseOutput: "", converter: c) == "软件", "As recognized: no guarded pass")
check(ZhScriptBackend.guarded("這個软件", chineseOutput: "tw", converter: c) == "這個軟體", "guarded tw")

check(!ZhScriptConverter.isChinese("会議の資料"), "kana → not Chinese")
check(ZhScriptConverter.isChinese("后来"), "Han → Chinese")

print(failures == 0 ? "ZhScriptChecks: all \(parity.count + pipeline.count) cases + \(live.count) live sequences pass" : "ZhScriptChecks: \(failures) FAIL")
exit(failures == 0 ? 0 : 1)
