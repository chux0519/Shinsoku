import Foundation

// Host-side checks for KeychainKeys (not part of any Xcode target). Run:
//   mobile/ios/ShinsokuKeyboard/KeychainChecks/run.sh
// No keychain access here: only group validation and that a key never prints.

var failures = 0
func check(_ condition: Bool, _ name: String, line: Int = #line) {
    if !condition {
        failures += 1
        print("FAIL \(name) (line \(line))")
    }
}

let good = "EXAMPLETEAM.net.potafree.shinsoku.shared"
check(KeychainKeys.isValidGroup(good), "team-prefixed group")
check(!KeychainKeys.isValidGroup("net.potafree.shinsoku.shared"), "unexpanded prefix rejected")
check(!KeychainKeys.isValidGroup("$(AppIdentifierPrefix)net.potafree.shinsoku.shared"), "literal variable rejected")
check(!KeychainKeys.isValidGroup("EXAMPLETEAM.net.example.other"), "other group rejected")
check(!KeychainKeys.isValidGroup(""), "empty rejected")
check(KeychainKeys.sharedGroup([KeychainKeys.groupInfoKey: good]) == good, "group from Info.plist")
check(KeychainKeys.sharedGroup([:]) == nil, "no Info.plist entry → nil")
check(KeychainKeys.readString("provider_settings.sonioxApiKey", group: nil) == nil, "no group → no read")
check(!KeychainKeys.key(.sonioxApiKey, group: nil).isPresent, "no group → key missing")

// KB6: a key value never appears in descriptions (logs use string interpolation).
let secret = KeychainKeys.ProviderKey(value: "example-secret-value")
check(secret.isPresent, "present")
check(!"\(secret)".contains("example-secret"), "description redacted")
check(!String(reflecting: secret).contains("example-secret"), "debugDescription redacted")
check(!KeychainKeys.ProviderKey(value: "  \n").isPresent, "blank key is missing")
check(KeychainKeys.Item.allCases.map(\.rawValue) == ["provider_settings.sonioxApiKey", "provider_settings.bailianApiKey"],
      "storage keys match ProviderSettingsStore")

if failures > 0 {
    print("\(failures) check(s) failed")
    exit(1)
}
print("KeychainChecks: all passed")
