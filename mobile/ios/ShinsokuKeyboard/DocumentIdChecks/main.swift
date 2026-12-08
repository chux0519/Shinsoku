import UIKit

// K5a crash fix: why `textDocumentProxy.documentIdentifier` must never be read directly, against UIKit's real protocol
// (Mac Catalyst). A host proxy whose getter returns nil (seen on iOS 27.2) makes the direct Swift read trap in
// `UUID._unconditionallyBridgeFromObjectiveC`; `KeyboardDocumentId.read` returns nil. `run.sh` runs both modes.

final class NilDocumentProxy: NSObject { @objc var documentIdentifier: NSUUID? { nil } }
final class DocumentProxy: NSObject {
    let id = NSUUID()
    @objc var documentIdentifier: NSUUID? { id }
}

let mode = CommandLine.arguments.dropFirst().first ?? "safe"
let nilProxy = NilDocumentProxy()
switch mode {
case "direct":
    // What `textDocumentProxy.documentIdentifier.uuidString` did: expected to trap (SIGTRAP).
    let proxy = unsafeBitCast(nilProxy as AnyObject, to: UITextDocumentProxy.self)
    print("direct read returned \(proxy.documentIdentifier.uuidString)")
    exit(0)
default:
    var failures = 0
    if KeyboardDocumentId.read(nilProxy) != nil { print("FAIL nil id should read as nil"); failures += 1 }
    let known = DocumentProxy()
    if KeyboardDocumentId.read(known) != known.id.uuidString { print("FAIL known id"); failures += 1 }
    // The same object through UIKit's protocol type, read safely.
    let typed = unsafeBitCast(nilProxy as AnyObject, to: UITextDocumentProxy.self)
    if KeyboardDocumentId.read(typed as AnyObject) != nil { print("FAIL typed nil id"); failures += 1 }
    print(failures == 0 ? "DocumentIdChecks safe read OK" : "DocumentIdChecks: \(failures) failure(s)")
    exit(failures == 0 ? 0 : 1)
}
