import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class KeyboardBridge {
  static const MethodChannel _channel = MethodChannel(
    'net.potafree.shinsoku/keyboard_bridge',
  );

  static Future<void> publishText(String text) async {
    // Sent as is: a profile's commit suffix (space, new line) is part of it.
    if (text.trim().isEmpty) {
      return;
    }

    await _channel.invokeMethod<void>('publishLatestText', {'text': text});
  }
}

class DeepLinkBridge {
  static const MethodChannel channel = MethodChannel(
    'net.potafree.shinsoku/deep_link',
  );

  // The resolved value, not a Future (M13).
  static String? _scheme;

  /// This build's URL scheme (Info.plist `ShinsokuURLScheme`, per flavor:
  /// mobile/ios/Flavor.xcconfig). Null when the host doesn't say (tests,
  /// other platforms): the host already forwards only its own scheme.
  static Future<String?> scheme() async {
    if (_scheme != null) return _scheme;
    try {
      _scheme = await channel.invokeMethod<String>('scheme');
    } catch (_) {
      return null;
    }
    return _scheme;
  }

  @visibleForTesting
  static void resetScheme() => _scheme = null;

  /// Whether [uri] is one of this app's links.
  static Future<bool> isAppLink(Uri uri) async {
    final expected = await scheme();
    return expected == null || uri.scheme == expected;
  }
}
