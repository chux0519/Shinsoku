// polish-01 P1: post-processing ("polish") with any OpenAI-compatible API.
//
// One place for the presets, base URL rules, request quirks and the error
// parser. The keyboard's Swift port (`ios/ShinsokuKeyboard/ProviderWire.swift`,
// `PolishWire`) follows the same rules; both are checked against the shared
// fixtures in `test/fixtures/providers/polish.json` and `polish_rules.json`.
// Nothing here logs; the key only goes into the Authorization header.
import 'dart:convert';

/// A post-processing provider preset. Every field stays editable; the preset
/// sets the base URL, the default model and the request quirks.
class PolishPreset {
  const PolishPreset({
    required this.id,
    required this.label,
    required this.base,
    required this.defaultModel,
    required this.quirks,
    this.usesBailianKey = false,
  });

  final String id;

  /// Brand name (not translated). `custom` gets a localized label in the UI.
  final String label;
  final String base;
  final String defaultModel;
  final PolishQuirks quirks;

  /// "Same as recognition": with no own key, the Bailian recognition key.
  final bool usesBailianKey;
}

/// Optional request fields per preset (research #91 §5). Fields not listed are
/// never sent: unknown fields can make strict servers answer 400.
class PolishQuirks {
  const PolishQuirks({
    this.enableThinkingFalse = false,
    this.temperatureZero = true,
  });

  /// Bailian (Qwen3): `enable_thinking: false`.
  final bool enableThinkingFalse;

  /// `temperature: 0`, except for reasoning models (see [isReasoningModel]).
  final bool temperatureZero;
}

const polishPresetBailianCn = 'bailian_cn';
const polishPresetBailianIntl = 'bailian_intl';
const polishPresetCustom = 'custom';

const _bailianQuirks = PolishQuirks(enableThinkingFalse: true);

/// Order = order in the picker. Default for new users: Bailian CN, qwen-flash.
const polishPresets = <PolishPreset>[
  PolishPreset(
    id: polishPresetBailianCn,
    label: 'Bailian (China)',
    base: 'https://dashscope.aliyuncs.com/compatible-mode/v1',
    defaultModel: 'qwen-flash',
    quirks: _bailianQuirks,
    usesBailianKey: true,
  ),
  PolishPreset(
    id: polishPresetBailianIntl,
    label: 'Bailian (International)',
    base: 'https://dashscope-intl.aliyuncs.com/compatible-mode/v1',
    defaultModel: 'qwen-flash',
    quirks: _bailianQuirks,
    usesBailianKey: true,
  ),
  PolishPreset(
    id: 'deepseek',
    label: 'DeepSeek',
    base: 'https://api.deepseek.com/v1',
    defaultModel: 'deepseek-chat',
    // Research §5: no temperature for DeepSeek (ignored by reasoning ids).
    quirks: PolishQuirks(temperatureZero: false),
  ),
  PolishPreset(
    id: 'moonshot_cn',
    label: 'Moonshot / Kimi (China)',
    base: 'https://api.moonshot.cn/v1',
    defaultModel: 'kimi-latest',
    quirks: PolishQuirks(),
  ),
  PolishPreset(
    id: 'moonshot_intl',
    label: 'Moonshot / Kimi (International)',
    base: 'https://api.moonshot.ai/v1',
    defaultModel: 'kimi-latest',
    quirks: PolishQuirks(),
  ),
  PolishPreset(
    id: 'siliconflow',
    label: 'SiliconFlow',
    base: 'https://api.siliconflow.cn/v1',
    defaultModel: 'Qwen/Qwen3-8B',
    quirks: PolishQuirks(),
  ),
  PolishPreset(
    id: 'openrouter',
    label: 'OpenRouter',
    base: 'https://openrouter.ai/api/v1',
    defaultModel: 'openai/gpt-4o-mini',
    quirks: PolishQuirks(),
  ),
  PolishPreset(
    id: 'openai',
    label: 'OpenAI',
    base: 'https://api.openai.com/v1',
    defaultModel: 'gpt-4o-mini',
    quirks: PolishQuirks(),
  ),
  PolishPreset(
    id: 'groq',
    label: 'Groq',
    base: 'https://api.groq.com/openai/v1',
    defaultModel: 'llama-3.1-8b-instant',
    quirks: PolishQuirks(),
  ),
  PolishPreset(
    id: polishPresetCustom,
    label: 'Custom',
    base: '',
    defaultModel: '',
    quirks: PolishQuirks(),
  ),
];

/// The preset with [id]; unknown ids are Custom (never another provider's
/// quirks).
PolishPreset polishPresetFor(String id) => polishPresets.firstWhere(
  (p) => p.id == id,
  orElse: () => polishPresets.last,
);

/// Preset of a build from before polish-01 (only Bailian existed): the intl
/// domain → Bailian intl, anything else → Bailian CN (same key as before).
String legacyPolishPreset(String bailianApiBase) =>
    bailianApiBase.contains('dashscope-intl')
    ? polishPresetBailianIntl
    : polishPresetBailianCn;

/// Base URL as stored: trimmed, no trailing `/`, a pasted `/chat/completions`
/// or `/models` suffix removed.
String normalizePolishBase(String raw) {
  var base = raw.trim();
  while (base.endsWith('/')) {
    base = base.substring(0, base.length - 1);
  }
  for (final suffix in const ['/chat/completions', '/models']) {
    if (base.toLowerCase().endsWith(suffix)) {
      base = base.substring(0, base.length - suffix.length);
      while (base.endsWith('/')) {
        base = base.substring(0, base.length - 1);
      }
    }
  }
  return base;
}

/// What is wrong or notable about a base URL (Settings shows these).
enum PolishBaseIssue {
  /// Not an http(s) URL with a host.
  invalid,

  /// Plain http to a public host: blocked (ATS, keys in clear text).
  insecure,

  /// No version segment (`/v1`, `/compatible-mode/v1`): the most common
  /// mistake (research §2).
  noVersion,

  /// A LAN / localhost host: works in the app only, not in the keyboard.
  localNetwork,
}

/// Host of a private network: localhost, RFC 1918, link-local, `.local`,
/// IPv6 loopback / unique-local.
bool isLocalNetworkHost(String host) {
  final h = host.toLowerCase();
  if (h == 'localhost' || h.endsWith('.local') || h == '::1') return true;
  if (h.startsWith('fc') || h.startsWith('fd')) return h.contains(':');
  final parts = h.split('.');
  if (parts.length != 4) return false;
  final n = parts.map(int.tryParse).toList();
  if (n.any((v) => v == null || v < 0 || v > 255)) return false;
  final a = n[0]!, b = n[1]!;
  return a == 10 ||
      a == 127 ||
      (a == 172 && b >= 16 && b <= 31) ||
      (a == 192 && b == 168) ||
      (a == 169 && b == 254);
}

Set<PolishBaseIssue> polishBaseIssues(String base) {
  final uri = Uri.tryParse(normalizePolishBase(base));
  if (uri == null ||
      !(uri.scheme == 'https' || uri.scheme == 'http') ||
      uri.host.isEmpty) {
    return {PolishBaseIssue.invalid};
  }
  final issues = <PolishBaseIssue>{};
  final local = isLocalNetworkHost(uri.host);
  if (local) issues.add(PolishBaseIssue.localNetwork);
  if (uri.scheme == 'http' && !local) issues.add(PolishBaseIssue.insecure);
  if (!RegExp(r'/v\d+[a-z0-9]*(/|$)').hasMatch(uri.path)) {
    issues.add(PolishBaseIssue.noVersion);
  }
  return issues;
}

/// Reasoning models reject a non-default temperature (OpenAI o-series,
/// gpt-5, DeepSeek reasoner, Kimi thinking).
bool isReasoningModel(String model) {
  final id = model.toLowerCase().split('/').last;
  return RegExp(r'^(o\d|gpt-5)').hasMatch(id) ||
      id.contains('reasoner') ||
      id.contains('thinking') ||
      RegExp(r'(^|[-_])r1([-_:]|$)').hasMatch(id);
}

/// Everything a polish request needs (app settings or the keyboard's copy).
class PolishTarget {
  const PolishTarget({
    required this.preset,
    required this.base,
    required this.apiKey,
    required this.model,
  });

  final String preset;
  final String base;
  final String apiKey;
  final String model;

  PolishPreset get presetInfo => polishPresetFor(preset);

  Uri endpoint(String path) => Uri.parse('${normalizePolishBase(base)}$path');

  Map<String, String> get headers => {
    if (apiKey.trim().isNotEmpty) 'Authorization': 'Bearer ${apiKey.trim()}',
    'Content-Type': 'application/json',
  };

  @override
  String toString() => 'PolishTarget($preset, $base, $model, key hidden)';
}

/// Optional fields a server may reject; a 400 naming one is retried once
/// without it.
const polishOptionalFields = ['enable_thinking', 'temperature'];

/// `/chat/completions` body for [target], without the fields in [drop].
/// [scriptLine] (zh-hant-01, `zhPromptLine`) goes between the intent and the closing line; empty = none.
Map<String, Object?> polishRequestBody(
  PolishTarget target, {
  required String intent,
  required String transcript,
  Set<String> drop = const {},
  String scriptLine = '',
}) {
  final quirks = target.presetInfo.quirks;
  return {
    'model': target.model,
    'messages': [
      {
        'role': 'system',
        'content': scriptLine.isEmpty
            ? '$intent\nReturn only the final text.'
            : '$intent\n$scriptLine\nReturn only the final text.',
      },
      {'role': 'user', 'content': transcript},
    ],
    if (quirks.enableThinkingFalse && !drop.contains('enable_thinking'))
      'enable_thinking': false,
    if (quirks.temperatureZero &&
        !isReasoningModel(target.model) &&
        !drop.contains('temperature'))
      'temperature': 0,
  };
}

enum PolishFailureKind {
  /// The model is gone or not available to this key (404, model_not_found,
  /// 400/422 naming the model). The text is kept, no fallback model.
  modelUnavailable,

  /// 401/403.
  keyRejected,

  /// 404 that does not name the model: wrong base URL (no flag, no model
  /// warning).
  endpointNotFound,

  /// A LAN host from the keyboard (no local-network permission there).
  unavailableInKeyboard,
  other,
}

/// A failed polish call. [message] is the provider's text (log only, M10).
class PolishFailure implements Exception {
  const PolishFailure(
    this.kind,
    this.message, {
    this.model = '',
    this.status = 0,
  });

  final PolishFailureKind kind;
  final String message;
  final String model;

  /// HTTP status (0 = none).
  final int status;

  @override
  String toString() => message;
}

/// The provider's error message: `{error:{message}}`, `{error:"…"}`, or a
/// top-level `{code, message}` (SiliconFlow); else `HTTP <status>`.
String polishErrorMessage(int status, Object? decoded) {
  if (decoded is Map) {
    final error = decoded['error'];
    if (error is Map && error['message'] is String) {
      return error['message'] as String;
    }
    if (error is String && error.isNotEmpty) return error;
    if (decoded['message'] is String) return decoded['message'] as String;
  }
  return 'HTTP $status';
}

String _errorCode(Object? decoded) {
  if (decoded is! Map) return '';
  final error = decoded['error'];
  final parts = error is Map
      ? [error['code'], error['type']]
      : [decoded['code']];
  return parts.whereType<Object>().join(' ');
}

/// Classifies a non-2xx answer. A 404 is model-unavailable only when the
/// code says so (`model_not_found`, `resource_not_found*`) or the message
/// names the model; any other 404 (a base without `/v1`, an HTML page) is
/// [PolishFailureKind.endpointNotFound].
PolishFailure parsePolishError(int status, Object? decoded, String model) {
  final message = polishErrorMessage(status, decoded);
  final code = _errorCode(decoded).toLowerCase();
  final lower = message.toLowerCase();
  final namesModel =
      lower.contains('model') ||
      (model.trim().isNotEmpty && lower.contains(model.trim().toLowerCase()));
  final PolishFailureKind kind;
  if (status == 401 || status == 403) {
    kind = PolishFailureKind.keyRejected;
  } else if (code.contains('model_not_found') ||
      code.contains('resource_not_found') ||
      ((status == 404 || status == 400 || status == 422) && namesModel)) {
    kind = PolishFailureKind.modelUnavailable;
  } else if (status == 404) {
    kind = PolishFailureKind.endpointNotFound;
  } else {
    kind = PolishFailureKind.other;
  }
  return PolishFailure(kind, message, model: model, status: status);
}

/// The optional field a 400/422 complains about (one we sent), else null.
String? rejectedOptionalField(
  int status,
  Object? decoded,
  Map<String, Object?> body,
) {
  if (status != 400 && status != 422) return null;
  final message = polishErrorMessage(status, decoded).toLowerCase();
  for (final field in polishOptionalFields) {
    if (body.containsKey(field) && message.contains(field)) return field;
  }
  return null;
}

/// Polished text from a 2xx body; an empty answer keeps [transcript].
String parsePolishContent(Object? decoded, String transcript) {
  final content =
      ((((decoded as Map?)?['choices'] as List?)?.firstOrNull
                  as Map?)?['message']
              as Map?)?['content']
          as String?;
  final trimmed = content?.trim() ?? '';
  return trimmed.isEmpty ? transcript : trimmed;
}

/// One POST; returns (status, decoded JSON). Injected so tests and the app
/// share [runPolish].
typedef PolishPost =
    Future<(int, Object?)> Function(
      Uri url,
      Map<String, String> headers,
      String body,
    );

/// The polish call: one request, at most one retry without an optional field
/// the server rejected. Throws [PolishFailure]; timeouts propagate.
Future<String> runPolish(
  PolishTarget target, {
  required String intent,
  required String transcript,
  required PolishPost post,
  String scriptLine = '',
}) async {
  final drop = <String>{};
  for (var attempt = 0; ; attempt++) {
    final body = polishRequestBody(
      target,
      intent: intent,
      transcript: transcript,
      drop: drop,
      scriptLine: scriptLine,
    );
    final (status, decoded) = await post(
      target.endpoint('/chat/completions'),
      target.headers,
      jsonEncode(body),
    );
    if (status >= 200 && status < 300) {
      if (decoded is! Map) {
        throw PolishFailure(
          PolishFailureKind.other,
          'Polish response is not JSON (HTTP $status).',
          model: target.model,
        );
      }
      return parsePolishContent(decoded, transcript);
    }
    final field = attempt == 0
        ? rejectedOptionalField(status, decoded, body)
        : null;
    if (field != null) {
      drop.add(field);
      continue;
    }
    throw parsePolishError(status, decoded, target.model);
  }
}
