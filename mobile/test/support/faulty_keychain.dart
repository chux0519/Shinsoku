import 'package:shinsoku_mobile/services/provider_configs.dart';
import 'package:shinsoku_mobile/services/shared_keychain.dart';

/// In-memory keychain (no access groups). [failWriteAt]: that write (counted
/// from 0) throws and stores nothing; [locked]: every write throws;
/// [listReadFails]: reading the configuration list throws.
class FaultyKeychain implements KeychainBackend {
  final values = <String, String>{};
  int writes = 0;
  int? failWriteAt;
  bool locked = false;
  bool listReadFails = false;

  @override
  Future<String?> read(String key, {String? group}) async {
    if (listReadFails && ProviderConfigStore.isConfigKey(key)) {
      throw StateError('locked');
    }
    return values[key];
  }

  @override
  Future<void> write(String key, String value, {String? group}) async {
    final n = writes++;
    if (locked || n == failWriteAt) throw StateError('write failed');
    values[key] = value;
  }

  @override
  Future<void> delete(String key, {String? group}) async => values.remove(key);

  @override
  Future<Set<String>> keys() async => values.keys.toSet();
}
