import 'dart:convert';

/// provider-import-01 scope 3: statuses whose server message is shown to the
/// person (a relay saying "daily limit reached" or "unknown token", a
/// provider saying "balance exhausted"). Other statuses, and these without a
/// readable message, keep the generic, localized failure lines.
const providerMessageStatuses = {401, 402, 403, 429};

/// Longest provider message shown (characters).
const providerMessageMaxLength = 160;

/// The recognition or post-processing server refused with a readable
/// [message] (plain text, one line, at most [providerMessageMaxLength]).
/// `describeFailure` shows it instead of the generic failure.
class ProviderMessageFailure implements Exception {
  const ProviderMessageFailure(this.status, this.message);

  final int status;
  final String message;

  @override
  String toString() => 'ProviderMessageFailure($status): $message';
}

/// The message a [status] answer carries, ready to show; null when the
/// status is not one of [providerMessageStatuses] or there is nothing
/// readable. [body] is the raw response text; JSON `error.message`,
/// `error` (string) or `message` wins, else short non-HTML text.
String? readableProviderMessage(int status, String body) {
  if (!providerMessageStatuses.contains(status)) return null;
  String? raw;
  try {
    raw = providerJsonMessage(jsonDecode(body));
  } on FormatException {
    final text = body.trim();
    if (text.length <= 300 &&
        !text.startsWith('<') &&
        !text.contains('<html')) {
      raw = text;
    }
  }
  final plain = plainProviderMessage(raw ?? '');
  return plain.isEmpty ? null : plain;
}

/// `{error:{message}}`, `{error:"…"}` or `{message}`; else null.
String? providerJsonMessage(Object? decoded) {
  if (decoded is! Map) return null;
  final error = decoded['error'];
  if (error is Map && error['message'] is String) {
    return error['message'] as String;
  }
  if (error is String && error.isNotEmpty) return error;
  final message = decoded['message'];
  return message is String ? message : null;
}

/// One line of plain text: control characters and runs of white space become
/// one space; cut at [providerMessageMaxLength] with an ellipsis.
String plainProviderMessage(String raw) {
  final plain = raw
      .replaceAll(RegExp(r'[\x00-\x1f\x7f\u2028\u2029]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (plain.length <= providerMessageMaxLength) return plain;
  return '${plain.substring(0, providerMessageMaxLength - 1).trimRight()}…';
}

/// A [ProviderMessageFailure] for a readable 401/402/403/429 answer, else null.
ProviderMessageFailure? providerMessageFailure(int status, String body) {
  final message = readableProviderMessage(status, body);
  return message == null ? null : ProviderMessageFailure(status, message);
}
