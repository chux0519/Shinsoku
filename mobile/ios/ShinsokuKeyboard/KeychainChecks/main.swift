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

// Example ids only (R09: real group ids live in Flavor.xcconfig / Info.plist).
let app = "group.example.app"
let good = "EXAMPLE123.example.app.shared"
check(KeychainKeys.isValidGroup(good, appGroup: app), "team-prefixed group of this flavor")
check(!KeychainKeys.isValidGroup("example.app.shared", appGroup: app), "unexpanded prefix rejected")
check(!KeychainKeys.isValidGroup("$(AppIdentifierPrefix)example.app.shared", appGroup: app), "literal variable rejected")
check(!KeychainKeys.isValidGroup("EXAMPLE123.example.app.dev.shared", appGroup: app), "other flavor rejected")
check(!KeychainKeys.isValidGroup("EXAMPLE123.example.app.shared", appGroup: "group.example.app.dev"), "dev app ≠ prod group")
check(!KeychainKeys.isValidGroup("EXAMPLE123.example.other", appGroup: app), "other group rejected")
check(!KeychainKeys.isValidGroup(good, appGroup: "$(SHINSOKU_APP_GROUP)"), "unexpanded app group rejected")
check(!KeychainKeys.isValidGroup("", appGroup: app), "empty rejected")
let info: [String: Any] = [KeychainKeys.groupInfoKey: good, KeychainKeys.appGroupInfoKey: app]
check(KeychainKeys.sharedGroup(info) == good, "group from Info.plist")
check(KeychainKeys.sharedGroup([KeychainKeys.groupInfoKey: good]) == nil, "no App Group entry → nil")
check(KeychainKeys.sharedGroup([:]) == nil, "no Info.plist entry → nil")
check(KeychainKeys.readString("provider_settings.sonioxApiKey", group: nil) == nil, "no group → no read")
check(!KeychainKeys.key(.sonioxApiKey, group: nil).isPresent, "no group → key missing")

// KB6: a key value never appears in descriptions (logs use string interpolation).
let secret = KeychainKeys.ProviderKey(value: "example-secret-value")
check(secret.isPresent, "present")
check(!"\(secret)".contains("example-secret"), "description redacted")
check(!String(reflecting: secret).contains("example-secret"), "debugDescription redacted")
check(!KeychainKeys.ProviderKey(value: "  \n").isPresent, "blank key is missing")
check(KeychainKeys.Item.allCases.map(\.rawValue) == ["provider_settings.sonioxApiKey", "provider_settings.bailianApiKey",
                                                    "provider_settings.polishApiKey"],
      "storage keys match ProviderSettingsStore")
// polish-01: the keyboard's only write is the flag, and only into a known group.
check(!KeychainKeys.writeModelUnavailable("example-model", group: nil), "no group → no write")
check(KeychainKeys.modelUnavailableAccount == "provider_settings.polishModelUnavailable", "flag account (Dart)")

if failures > 0 {
    print("\(failures) check(s) failed")
    exit(1)
}
print("KeychainChecks: all passed")
