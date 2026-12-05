import Foundation
import Security

/// kb-inline-01 K2: read-only access to the keychain items the app shares with the keyboard (invariant KB6).
///
/// The app (Dart, `mobile/lib/services/shared_keychain.dart`) keeps provider settings and voice profiles in the
/// access group `<team>.net.potafree.shinsoku.shared`, written by flutter_secure_storage: generic passwords with
/// service `flutter_secure_storage_service`, account = storage key, value = UTF-8. The keyboard never writes,
/// never logs a value, and never copies a key anywhere else (App Group, UserDefaults, journal).
/// Needs Full Access; without it every read returns nil. Foundation + Security only (host-compilable).
enum KeychainKeys {
    static let service = "flutter_secure_storage_service"
    static let groupInfoKey = "ShinsokuKeychainGroup"

    /// Storage keys, as in `ProviderSettingsStore` / `VoiceProfileStore` (Dart).
    enum Item: String, CaseIterable {
        case sonioxApiKey = "provider_settings.sonioxApiKey"
        case bailianApiKey = "provider_settings.bailianApiKey"
    }

    /// A provider key. `description` never shows the value, so string interpolation into a log is safe.
    struct ProviderKey: CustomStringConvertible, CustomDebugStringConvertible {
        let value: String

        var isPresent: Bool { !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        var description: String { isPresent ? "ProviderKey(present)" : "ProviderKey(missing)" }
        var debugDescription: String { description }

        static let missing = ProviderKey(value: "")
    }

    /// The shared group from Info.plist (`$(AppIdentifierPrefix)` expanded at build time). Nil when the build
    /// did not expand the team prefix: reading without the right group could return another app's item.
    static func sharedGroup(_ info: [String: Any]? = Bundle.main.infoDictionary) -> String? {
        guard let group = info?[groupInfoKey] as? String, isValidGroup(group) else { return nil }
        return group
    }

    static func isValidGroup(_ group: String) -> Bool {
        !group.isEmpty && !group.contains("$(") && !group.hasPrefix("net.potafree.")
            && group.hasSuffix(".net.potafree.shinsoku.shared")
    }

    /// A provider key from the shared group; `.missing` when absent, empty, or unreadable.
    static func key(_ item: Item, group: String? = sharedGroup()) -> ProviderKey {
        readString(item.rawValue, group: group).map(ProviderKey.init(value:)) ?? .missing
    }

    /// Any shared item as a string (non-secret settings: provider, models, hints, profiles). Nil when absent,
    /// when the group is unknown, or on any keychain error.
    static func readString(_ account: String, group: String? = sharedGroup()) -> String? {
        guard let group else { return nil }
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account,
            kSecAttrAccessGroup: group,
            kSecAttrSynchronizable: kSecAttrSynchronizableAny,
            kSecMatchLimit: kSecMatchLimitOne,
            kSecReturnData: true,
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess, let data = result as? Data else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }
}
