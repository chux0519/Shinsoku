import 'package:flutter/services.dart';

/// kb-inline-01 K5a: the kill switch "Record inside the keyboard"
/// (Settings › Keyboard). Stored natively in the App Group as
/// `kb.recordInKeyboard` (the key the keyboard reads, KB1); absent means on.
/// Only a bool crosses the channel — never text or keys (KB6).
abstract interface class KeyboardRecordSettingBridge {
  /// The stored value, or null when never written (= on).
  Future<bool?> read();
  Future<void> write(bool value);
}

class MethodChannelKeyboardRecordSetting
    implements KeyboardRecordSettingBridge {
  const MethodChannelKeyboardRecordSetting();

  static const MethodChannel channel = MethodChannel(
    'net.potafree.shinsoku/keyboard_bridge',
  );

  @override
  Future<bool?> read() => channel.invokeMethod<bool>('recordInKeyboard');

  @override
  Future<void> write(bool value) =>
      channel.invokeMethod<void>('setRecordInKeyboard', {'value': value});
}

/// Best-effort store: without the native channel (tests, other platforms) it
/// keeps the value in memory and reports the default (on).
class KeyboardRecordSetting {
  KeyboardRecordSetting({
    KeyboardRecordSettingBridge bridge =
        const MethodChannelKeyboardRecordSetting(),
  }) : _bridge = bridge;

  final KeyboardRecordSettingBridge _bridge;

  static const bool defaultValue = true;

  Future<bool> load() async {
    try {
      return await _bridge.read() ?? defaultValue;
    } on MissingPluginException {
      return defaultValue;
    } on PlatformException {
      return defaultValue;
    }
  }

  /// Returns whether the value was stored.
  Future<bool> save(bool value) async {
    try {
      await _bridge.write(value);
      return true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
