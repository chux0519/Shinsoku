import 'dart:convert';

import 'package:shinsoku_mobile/services/polish_provider.dart';
import 'package:shinsoku_mobile/services/provider_settings.dart';
import 'package:shinsoku_mobile/services/region_defaults.dart';
import 'package:shinsoku_mobile/services/transcription_service.dart';

/// provider-import-01: a one-tap provider setup link,
/// `<scheme>://setup?c=<base64url(JSON)>` (format in
/// `docs/iterations/provider-import-01/PLAN.md`). The config is all in the
/// link; keys never appear in logs, errors or [toString].

/// Longest link accepted (the whole URL).
const providerLinkMaxLength = 8 * 1024;

/// Newest link format this build reads.
const providerLinkVersion = 1;

enum ProviderLinkProblem {
  /// `v` is newer than [providerLinkVersion].
  newerVersion,

  /// A URL is not `wss://` (recognition) / `https://` (post-processing) with
  /// a host.
  insecureUrl,

  /// Longer than [providerLinkMaxLength].
  tooLong,

  /// Not base64, not JSON, wrong types, unknown provider, or nothing to set.
  malformed,
}

/// Why a link was refused. Carries no link content (it may hold keys).
class ProviderLinkException implements Exception {
  const ProviderLinkException(this.problem);

  final ProviderLinkProblem problem;

  @override
  String toString() => 'ProviderLinkException(${problem.name})';
}

class ProviderLinkAsr {
  const ProviderLinkAsr({
    required this.provider,
    this.url = '',
    this.key = '',
    this.model = '',
  });

  /// `soniox` or `bailian`.
  final String provider;

  /// Realtime WebSocket URL; empty = keep the stored one.
  final String url;
  final String key;
  final String model;

  @override
  String toString() => 'ProviderLinkAsr($provider, $url, $model, key hidden)';
}

class ProviderLinkPolish {
  const ProviderLinkPolish({this.base = '', this.key = '', this.model = ''});

  /// OpenAI-compatible base (`…/v1`); empty = keep the stored preset and base.
  final String base;
  final String key;
  final String model;

  @override
  String toString() => 'ProviderLinkPolish($base, $model, key hidden)';
}

class ProviderLink {
  const ProviderLink({this.label = '', this.asr, this.polish});

  final String label;
  final ProviderLinkAsr? asr;
  final ProviderLinkPolish? polish;

  /// [current] with what this link names; everything else unchanged.
  /// Recognition switches the active provider to the link's (Bailian:
  /// streaming mode, the mode the realtime URL serves). Post-processing with
  /// a base uses the Custom preset.
  ProviderSettings applyTo(ProviderSettings current) {
    var next = current;
    final asr = this.asr;
    if (asr != null) {
      next = asr.provider == speechProviderSoniox
          ? next.copyWith(
              speechProvider: speechProviderSoniox,
              sonioxRealtimeUrl: _or(asr.url, next.sonioxRealtimeUrl),
              sonioxApiKey: _or(asr.key, next.sonioxApiKey),
              sonioxModel: _or(asr.model, next.sonioxModel),
            )
          : next.copyWith(
              speechProvider: speechProviderBailian,
              bailianAsrMode: bailianAsrModeRealtime,
              bailianRealtimeUrl: _or(asr.url, next.bailianRealtimeUrl),
              bailianApiKey: _or(asr.key, next.bailianApiKey),
              bailianRealtimeModel: _or(asr.model, next.bailianRealtimeModel),
            );
    }
    final polish = this.polish;
    if (polish != null) {
      final model = polish.model.isNotEmpty
          ? polish.model
          : current.effectivePolishModel;
      next = next.copyWith(
        polishPreset: polish.base.isNotEmpty ? polishPresetCustom : null,
        polishApiBase: polish.base.isNotEmpty
            ? normalizePolishBase(polish.base)
            : null,
        polishApiKey: _or(polish.key, next.polishApiKey),
        // Pin the model too: before polish-01 values were set, an empty
        // model reads from the legacy field.
        polishModel: model,
      );
    }
    return next;
  }

  @override
  String toString() => 'ProviderLink($label, $asr, $polish)';
}

String _or(String value, String fallback) => value.isEmpty ? fallback : value;

/// The `c` payload of [link]; throws [ProviderLinkException].
ProviderLink parseProviderLink(Uri link) {
  if (link.toString().length > providerLinkMaxLength) {
    throw const ProviderLinkException(ProviderLinkProblem.tooLong);
  }
  String? payload;
  for (final part in link.query.split('&')) {
    if (part.startsWith('c=')) {
      try {
        payload = Uri.decodeComponent(part.substring(2));
      } on ArgumentError {
        throw const ProviderLinkException(ProviderLinkProblem.malformed);
      }
    }
  }
  if (payload == null || payload.isEmpty) {
    throw const ProviderLinkException(ProviderLinkProblem.malformed);
  }
  return decodeProviderLinkPayload(payload);
}

/// Decodes base64url (padding optional; `+` `/` and spaces from a
/// form-decoded `+` tolerated) JSON into a validated [ProviderLink].
ProviderLink decodeProviderLinkPayload(String payload) {
  if (payload.length > providerLinkMaxLength) {
    throw const ProviderLinkException(ProviderLinkProblem.tooLong);
  }
  final Object? json;
  try {
    var b64 = payload
        .trim()
        .replaceAll(' ', '+')
        .replaceAll('+', '-')
        .replaceAll('/', '_')
        .replaceAll('=', '');
    b64 = b64.padRight(b64.length + (4 - b64.length % 4) % 4, '=');
    json = jsonDecode(utf8.decode(base64Url.decode(b64)));
  } on FormatException {
    throw const ProviderLinkException(ProviderLinkProblem.malformed);
  }
  if (json is! Map<String, Object?>) {
    throw const ProviderLinkException(ProviderLinkProblem.malformed);
  }
  final version = json['v'];
  if (version is! int || version < 1) {
    throw const ProviderLinkException(ProviderLinkProblem.malformed);
  }
  if (version > providerLinkVersion) {
    throw const ProviderLinkException(ProviderLinkProblem.newerVersion);
  }

  ProviderLinkAsr? asr;
  final rawAsr = json['asr'];
  if (rawAsr != null) {
    if (rawAsr is! Map<String, Object?>) {
      throw const ProviderLinkException(ProviderLinkProblem.malformed);
    }
    final provider = _string(rawAsr, 'provider');
    if (provider != speechProviderSoniox && provider != speechProviderBailian) {
      throw const ProviderLinkException(ProviderLinkProblem.malformed);
    }
    asr = ProviderLinkAsr(
      provider: provider,
      url: _url(rawAsr, 'url', 'wss'),
      key: _string(rawAsr, 'key'),
      model: _string(rawAsr, 'model'),
    );
  }

  ProviderLinkPolish? polish;
  final rawPolish = json['polish'];
  if (rawPolish != null) {
    if (rawPolish is! Map<String, Object?>) {
      throw const ProviderLinkException(ProviderLinkProblem.malformed);
    }
    polish = ProviderLinkPolish(
      base: _url(rawPolish, 'base', 'https'),
      key: _string(rawPolish, 'key'),
      model: _string(rawPolish, 'model'),
    );
    if (polish.base.isEmpty && polish.key.isEmpty && polish.model.isEmpty) {
      polish = null;
    }
  }
  if (asr == null && polish == null) {
    throw const ProviderLinkException(ProviderLinkProblem.malformed);
  }
  return ProviderLink(label: _label(json['label']), asr: asr, polish: polish);
}

/// A trimmed string field; absent = ''. Control characters refuse the link
/// (a key or model never has them).
String _string(Map<String, Object?> map, String name) {
  final value = map[name];
  if (value == null) return '';
  if (value is! String || value.length > 2048) {
    throw const ProviderLinkException(ProviderLinkProblem.malformed);
  }
  final trimmed = value.trim();
  if (RegExp(r'[\x00-\x1f\x7f]').hasMatch(trimmed)) {
    throw const ProviderLinkException(ProviderLinkProblem.malformed);
  }
  return trimmed;
}

String _url(Map<String, Object?> map, String name, String scheme) {
  final value = _string(map, name);
  if (value.isEmpty) return '';
  final uri = Uri.tryParse(value);
  if (uri == null ||
      uri.scheme.toLowerCase() != scheme ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty) {
    throw const ProviderLinkException(ProviderLinkProblem.insecureUrl);
  }
  return value;
}

/// The optional label: plain text, one line, at most 60 characters.
String _label(Object? value) {
  if (value is! String) return '';
  final plain = value
      .replaceAll(RegExp(r'[\x00-\x1f\x7f]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return plain.length <= 60 ? plain : '${plain.substring(0, 59)}…';
}

/// The host a URL names, for display ('' when none).
String providerLinkHost(String url) => Uri.tryParse(url)?.host ?? '';

/// provider-import-01 r2: the first `<scheme>://setup?…c=…` link in pasted
/// text (a chat message may wrap it in other words). [scheme] is this
/// build's; null (tests, a host that doesn't say) accepts any scheme, as
/// `DeepLinkBridge.isAppLink` does. Null when there is none. The link is not
/// validated here; [parseProviderLink] does that.
Uri? extractSetupLink(String text, {required String? scheme}) {
  final name = scheme == null
      ? r'[A-Za-z][A-Za-z0-9+.-]*'
      : RegExp.escape(scheme);
  // The scheme must not continue a longer one (`x-<scheme>://`), and the
  // query stops at the first character a link can't hold (space, CJK
  // punctuation, quotes, brackets).
  final match = RegExp(
    '(?<![A-Za-z0-9+.-])(?:$name)://setup\\?'
    r'(?:[A-Za-z0-9_.~-]+=[A-Za-z0-9_.~%-]*&)*'
    r'c=[A-Za-z0-9_\-+/=%]+',
    caseSensitive: false,
  ).firstMatch(text);
  return match == null ? null : Uri.tryParse(match.group(0)!);
}
