import Foundation
let data = try! Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]))
let obj = try! JSONSerialization.jsonObject(with: data) as! [String: Any]
var out: [[String: String]] = []
let t = StringTransform("Hans-Hant")
let t0 = Date()
for c in obj["cases"] as! [[String: Any]] {
  let h = c["zh_hans"] as! String, g = c["zh_tw"] as! String
  out.append(["id": c["id"] as! String,
              "icu": h.applyingTransform(t, reverse: false) ?? "<nil>",
              "icu_on_gold": g.applyingTransform(t, reverse: false) ?? "<nil>"])
}
FileHandle.standardError.write("icu ms: \(Date().timeIntervalSince(t0)*1000)\n".data(using: .utf8)!)
print(String(data: try! JSONSerialization.data(withJSONObject: out, options: []), encoding: .utf8)!)
