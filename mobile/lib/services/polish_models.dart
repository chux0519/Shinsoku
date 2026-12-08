// polish-01 P2: the model list of a post-processing provider
// (`GET {base}/models`, OpenAI shape), the chat-model filter, and an app-only
// cache per (preset, base). The keyboard never lists models.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shinsoku_mobile/services/polish_provider.dart';

/// One listed model. Extra fields only when the provider gives them.
class PolishModelInfo {
  const PolishModelInfo(this.id, {this.contextLength, this.reasoning = false});

  final String id;
  final int? contextLength;
  final bool reasoning;

  Map<String, Object?> toJson() => {
    'id': id,
    if (contextLength != null) 'context': contextLength,
    if (reasoning) 'reasoning': true,
  };

  static PolishModelInfo? fromJson(Object? raw) {
    if (raw is! Map || raw['id'] is! String) return null;
    return PolishModelInfo(
      raw['id'] as String,
      contextLength: raw['context'] is int ? raw['context'] as int : null,
      reasoning: raw['reasoning'] == true,
    );
  }
}

/// Ids that are not chat models (research #91 §3): providers without
/// capability metadata mix in ASR, TTS, embeddings, images. Deny list, so a
/// new chat model stays visible; "Show all" and manual entry cover misses.
const polishModelDenyList = [
  'embed',
  'rerank',
  'whisper',
  'asr',
  'tts',
  'speech',
  'audio',
  'realtime',
  'transcribe',
  'moderation',
  'guard',
  'dall-e',
  'image',
  'imagen',
  'sora',
  'vision-preview',
];

bool isLikelyChatModel(String id) {
  final lower = id.toLowerCase();
  return !polishModelDenyList.any(lower.contains);
}

enum PolishModelsFailureKind {
  /// 401/403.
  keyRejected,

  /// 404/405: the provider has no model list; type the id.
  noList,
  timeout,
  network,
  other,
}

class PolishModelsFailure implements Exception {
  const PolishModelsFailure(this.kind, this.message);

  final PolishModelsFailureKind kind;

  /// Provider text, log only (M10).
  final String message;

  @override
  String toString() => message;
}

/// Most pages followed (`has_more`); OpenRouter's whole list fits in one.
const polishModelsMaxPages = 10;
const polishModelsMaxIds = 3000;
const _listTimeout = Duration(seconds: 10);

/// Parses one page: `data[]` items with `id`; Groq `active: false` is
/// skipped; context/reasoning hints when present.
List<PolishModelInfo> parsePolishModelsPage(Object? decoded) {
  final data = decoded is Map ? decoded['data'] : decoded;
  if (data is! List) return const [];
  final out = <PolishModelInfo>[];
  for (final item in data) {
    if (item is! Map || item['id'] is! String) continue;
    if (item['active'] == false) continue;
    final id = (item['id'] as String).trim();
    if (id.isEmpty) continue;
    final context =
        item['context_length'] ??
        item['context_window'] ??
        item['contextLength'];
    out.add(
      PolishModelInfo(
        id,
        contextLength: context is int ? context : null,
        reasoning: item['supports_reasoning'] == true || isReasoningModel(id),
      ),
    );
  }
  return out;
}

/// `GET {base}/models` with the key, following `has_more` (`after=last_id`)
/// up to [polishModelsMaxPages]. Sorted by id, duplicates removed. Throws
/// [PolishModelsFailure].
Future<List<PolishModelInfo>> fetchPolishModels(
  PolishTarget target, {
  http.Client Function()? httpClient,
}) async {
  final client = (httpClient ?? http.Client.new)();
  final byId = <String, PolishModelInfo>{};
  try {
    String? after;
    for (var page = 0; page < polishModelsMaxPages; page++) {
      final base = target.endpoint('/models');
      final url = after == null
          ? base
          : base.replace(
              queryParameters: {...base.queryParameters, 'after': after},
            );
      final headers = {...target.headers}..remove('Content-Type');
      final http.Response response;
      try {
        response = await client
            .get(url, headers: headers)
            .timeout(_listTimeout);
      } on TimeoutException {
        throw const PolishModelsFailure(
          PolishModelsFailureKind.timeout,
          'Model list timed out.',
        );
      } on PolishModelsFailure {
        rethrow;
      } catch (error) {
        throw PolishModelsFailure(PolishModelsFailureKind.network, '$error');
      }
      Object? decoded;
      try {
        decoded = jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        decoded = null;
      }
      final status = response.statusCode;
      if (status < 200 || status >= 300) {
        final message = polishErrorMessage(status, decoded);
        throw PolishModelsFailure(switch (status) {
          401 || 403 => PolishModelsFailureKind.keyRejected,
          404 || 405 => PolishModelsFailureKind.noList,
          _ => PolishModelsFailureKind.other,
        }, message);
      }
      if (decoded is! Map && decoded is! List) {
        throw const PolishModelsFailure(
          PolishModelsFailureKind.noList,
          'Model list is not JSON.',
        );
      }
      final items = parsePolishModelsPage(decoded);
      for (final m in items) {
        byId.putIfAbsent(m.id, () => m);
      }
      final more = decoded is Map && decoded['has_more'] == true;
      final last = decoded is Map && decoded['last_id'] is String
          ? decoded['last_id'] as String
          : (items.isEmpty ? null : items.last.id);
      if (!more || last == null || last == after) break;
      if (byId.length >= polishModelsMaxIds) break;
      after = last;
    }
  } finally {
    client.close();
  }
  return byId.values.toList()..sort((a, b) => a.id.compareTo(b.id));
}

/// A remembered list and when it was fetched.
class PolishModelList {
  const PolishModelList(this.models, this.fetchedAt);

  final List<PolishModelInfo> models;
  final DateTime fetchedAt;

  bool contains(String id) => models.any((m) => m.id == id.trim());
}

/// App-only cache (a JSON file in Application Support; never the keychain,
/// the keyboard does not need it). Keyed by preset + normalised base.
class PolishModelCache {
  PolishModelCache({Future<File> Function()? file})
    : _file = file ?? _defaultFile;

  static final instance = PolishModelCache();

  final Future<File> Function() _file;

  static Future<File> _defaultFile() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/polish_models_cache.json');
  }

  static String keyFor(String preset, String base) =>
      '$preset|${normalizePolishBase(base)}';

  Future<Map<String, Object?>> _readAll() async {
    try {
      final file = await _file();
      if (!await file.exists()) return {};
      final decoded = jsonDecode(await file.readAsString());
      return decoded is Map<String, Object?> ? decoded : {};
    } catch (_) {
      return {};
    }
  }

  Future<PolishModelList?> read(String preset, String base) async {
    final entry = (await _readAll())[keyFor(preset, base)];
    if (entry is! Map) return null;
    final at = DateTime.tryParse('${entry['at']}');
    final models = entry['models'];
    if (at == null || models is! List) return null;
    return PolishModelList([
      for (final m in models)
        if (PolishModelInfo.fromJson(m) case final info?) info,
    ], at);
  }

  Future<void> write(String preset, String base, PolishModelList list) async {
    try {
      final all = await _readAll();
      all[keyFor(preset, base)] = {
        'at': list.fetchedAt.toUtc().toIso8601String(),
        'models': [for (final m in list.models) m.toJson()],
      };
      final file = await _file();
      await file.parent.create(recursive: true);
      await file.writeAsString(jsonEncode(all));
    } catch (_) {
      // A cache that cannot be written only costs a refetch.
    }
  }
}
