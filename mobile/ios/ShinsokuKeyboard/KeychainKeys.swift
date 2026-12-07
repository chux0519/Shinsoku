import Foundation
import Security

/// kb-inline-01 K2: read-only access to the keychain items the app shares with the keyboard (invariant KB6).
///
/// The app (Dart, `mobile/lib/services/shared_keychain.dart`) keeps provider settings and voice profiles in the
/// access group `<team>.<bundle base>.shared` (per flavor, mobile/ios/Flavor.xcconfig), written by flutter_secure_storage: generic passwords with
/// service `flutter_secure_storage_service`, account = storage key, value = UTF-8. The keyboard never writes a key
/// (its only write is the non-secret polish-01 flag `provider_settings.polishModelUnavailable`), never logs a value,
/// and never copies a key anywhere else (App Group, UserDefaults, journal).
/// Needs Full Access; without it every read returns nil. Foundation + Security only (host-compilable).
enum KeychainKeys {
    static let service = "flutter_secure_storage_service"
    static let groupInfoKey = "ShinsokuKeychainGroup"

    /// Storage keys, as in `ProviderSettingsStore` / `VoiceProfileStore` (Dart).
    enum Item: String, CaseIterable {
        case sonioxApiKey = "provider_settings.sonioxApiKey"
        case bailianApiKey = "provider_settings.bailianApiKey"
        case polishApiKey = "provider_settings.polishApiKey"
    }

    /// A provider key. `description` never shows the value, so string interpolation into a log is safe.
    struct ProviderKey: CustomStringConvertible, CustomDebugStringConvertible {
        let value: String

        var isPresent: Bool { !trimmedValue.isEmpty }
        var trimmedValue: String { value.trimmingCharacters(in: .whitespacesAndNewlines) }
        var description: String { isPresent ? "ProviderKey(present)" : "ProviderKey(missing)" }
        var debugDescription: String { description }

        static let missing = ProviderKey(value: "")
    }

    /// The shared group from Info.plist (`$(SHINSOKU_KEYCHAIN_GROUP)`, team prefix expanded at build time). Nil
    /// unless it is exactly `<team>.<base>.shared` for this build's App Group `group.<base>`: a mismatch or an
    /// unexpanded prefix could read another flavor's (or app's) items.
    static func sharedGroup(_ info: [String: Any]? = Bundle.main.infoDictionary) -> String? {
        guard
            let group = info?[groupInfoKey] as? String,
            let appGroup = info?[appGroupInfoKey] as? String,
            isValidGroup(group, appGroup: appGroup)
        else { return nil }
        return group
    }

    static let appGroupInfoKey = "ShinsokuAppGroup"

    static func isValidGroup(_ group: String, appGroup: String) -> Bool {
        guard appGroup.hasPrefix("group."), !appGroup.contains("$("),
            group.range(of: #"^[A-Z0-9]{10}\."#, options: .regularExpression) != nil
        else { return false }
        let base = appGroup.dropFirst("group.".count)
        return !base.isEmpty && group.dropFirst(11) == base + ".shared"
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

    /// polish-01: the model id the provider rejected, for the app's Settings warning.
    static let modelUnavailableAccount = "provider_settings.polishModelUnavailable"

    /// Writes the non-secret flag `polishModelUnavailable` into the shared group (pinned, M14), the way
    /// flutter_secure_storage stores it (accessible when unlocked), so the app reads it with `SharedKeychain`.
    /// Never used for keys. False when the group is unknown or the keychain refuses.
    @discardableResult
    static func writeModelUnavailable(_ model: String, group: String? = sharedGroup()) -> Bool {
        guard let group, let data = model.data(using: .utf8) else { return false }
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: modelUnavailableAccount,
            kSecAttrAccessGroup: group,
        ]
        let update = SecItemUpdate(query as CFDictionary, [kSecValueData: data] as CFDictionary)
        if update == errSecSuccess { return true }
        guard update == errSecItemNotFound else { return false }
        var add = query
        add[kSecValueData] = data
        add[kSecAttrAccessible] = kSecAttrAccessibleWhenUnlocked
        return SecItemAdd(add as CFDictionary, nil) == errSecSuccess
    }
}
