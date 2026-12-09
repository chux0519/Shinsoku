import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shinsoku_mobile/l10n/failure_text.dart';
import 'package:shinsoku_mobile/services/live_transcript.dart';
import 'package:shinsoku_mobile/services/polish_provider.dart';
import 'package:shinsoku_mobile/services/provider_message.dart';
import 'package:shinsoku_mobile/services/provider_settings.dart';
import 'package:shinsoku_mobile/services/transcription_service.dart';

import '../support/l10n.dart';

/// A loopback server: `/refuse/<status>` answers with [bodies] (no upgrade),
/// anything else upgrades and echoes text frames.
Future<HttpServer> _server(Map<int, String> bodies) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) async {
    final segments = request.uri.pathSegments;
    if (segments.length == 2 && segments.first == 'refuse') {
      final status = int.parse(segments[1]);
      request.response.statusCode = status;
      request.response.write(bodies[status] ?? '');
      await request.response.close();
      return;
    }
    final socket = await WebSocketTransformer.upgrade(request);
    socket.listen((data) => socket.add(data));
  });
  return server;
}

void main() {
  group('readableProviderMessage', () {
    test('JSON error.message / error / message, for 402/403/429 only', () {
      expect(
        readableProviderMessage(
          429,
          '{"error":{"message":"Daily limit reached."}}',
        ),
        'Daily limit reached.',
      );
      expect(
        readableProviderMessage(402, '{"error":"No balance"}'),
        'No balance',
      );
      expect(
        readableProviderMessage(403, '{"message":"Code disabled"}'),
        'Code disabled',
      );
      expect(
        readableProviderMessage(429, 'Slow down\n please'),
        'Slow down please',
      );
      expect(readableProviderMessage(500, '{"message":"Boom"}'), isNull);
      expect(
        readableProviderMessage(401, '{"message":"Unknown token"}'),
        'Unknown token',
      );
      expect(readableProviderMessage(400, '{"message":"Bad request"}'), isNull);
      expect(
        readableProviderMessage(429, '<html><body>429</body></html>'),
        isNull,
      );
      expect(readableProviderMessage(429, ''), isNull);
      expect(readableProviderMessage(429, '{"error":{}}'), isNull);
    });

    test('long messages are cut to one plain line', () {
      final message = readableProviderMessage(
        429,
        jsonEncode({'message': 'x\t' * 200}),
      )!;
      expect(message.length, lessThanOrEqualTo(providerMessageMaxLength));
      expect(message, endsWith('…'));
      expect(message, isNot(contains('\t')));
    });
  });

  group('describeFailure (A4)', () {
    test('429 with a JSON message shows it; 500 unchanged', () {
      final limited = parsePolishError(429, {
        'error': {'message': 'Daily limit reached.'},
      }, 'qwen-flash');
      expect(
        describeFailure(en, limited),
        en.failureProviderMessage('Daily limit reached.'),
      );
      final broken = parsePolishError(500, {
        'error': {'message': 'Internal'},
      }, 'qwen-flash');
      expect(describeFailure(en, broken), en.failureGeneric);
      // No readable message: the old classification.
      final bare = parsePolishError(429, null, 'qwen-flash');
      expect(describeFailure(en, bare), en.failureQuota);
      final key = parsePolishError(403, null, 'qwen-flash');
      expect(describeFailure(en, key), en.failureKeyInvalid);
      // 401: a relay's readable token message is shown; bare → key line.
      final token = parsePolishError(401, {
        'error': {'message': 'Unknown or disabled token.'},
      }, 'qwen-flash');
      expect(
        describeFailure(en, token),
        en.failureProviderMessage('Unknown or disabled token.'),
      );
      expect(
        describeFailure(en, parsePolishError(401, null, 'qwen-flash')),
        en.failureKeyInvalid,
      );
    });

    test('Soniox error frame with code 429 shows its message', () async {
      final socket = _FakeSocket();
      final session = await SonioxLiveSession.start(
        ProviderSettings.defaults().copyWith(sonioxApiKey: 'example-key'),
        connect: (uri, {headers}) => socket,
      );
      socket.incoming.add(
        jsonEncode({
          'error_code': 429,
          'error_message': 'Daily limit reached.',
        }),
      );
      await expectLater(
        session.finish(),
        throwsA(isA<ProviderMessageFailure>()),
      );
      socket.incoming.close().ignore();
      final other = _FakeSocket();
      final session2 = await SonioxLiveSession.start(
        ProviderSettings.defaults().copyWith(sonioxApiKey: 'example-key'),
        connect: (uri, {headers}) => other,
      );
      other.incoming.add(
        jsonEncode({'error_code': 500, 'error_message': 'Internal'}),
      );
      await expectLater(session2.finish(), throwsA(isA<StateError>()));
      other.incoming.close().ignore();
    });
  });

  group('connectWebSocket (handshake keeps the refusal)', () {
    late HttpServer server;
    setUp(() async {
      server = await _server({
        429: '{"error":{"message":"Daily limit reached."}}',
        401: '{"error":{"message":"Unknown or disabled token."}}',
        403: '',
        500: '{"error":{"message":"Internal"}}',
      });
    });
    tearDown(() => server.close(force: true));

    Uri url(String path) => Uri.parse('ws://127.0.0.1:${server.port}$path');

    test('a normal upgrade works (echo)', () async {
      final socket = await connectWebSocket(
        url('/ws'),
        headers: {'Authorization': 'Bearer example-key'},
      );
      socket.add('hello');
      expect(await socket.first, 'hello');
      await socket.close();
    });

    test('429 with a JSON message → ProviderMessageFailure', () async {
      await expectLater(
        connectWebSocket(url('/refuse/429')),
        throwsA(
          isA<ProviderMessageFailure>().having(
            (e) => e.message,
            'message',
            'Daily limit reached.',
          ),
        ),
      );
    });

    test('401 with a message → shown; 403 without a body → generic', () async {
      await expectLater(
        connectWebSocket(url('/refuse/401')),
        throwsA(
          isA<ProviderMessageFailure>().having(
            (e) => e.message,
            'message',
            'Unknown or disabled token.',
          ),
        ),
      );
      await expectLater(
        connectWebSocket(url('/refuse/403')),
        throwsA(isA<WebSocketException>()),
      );
    });

    test('500 → WebSocketException naming the status (generic line)', () async {
      Object? error;
      try {
        await connectWebSocket(url('/refuse/500'));
      } catch (e) {
        error = e;
      }
      expect(error, isA<WebSocketException>());
      expect(describeFailure(en, error!), en.failureNetwork);
    });

    test('through the channel: the live session shows the message', () async {
      final session = await SonioxLiveSession.start(
        ProviderSettings.defaults().copyWith(
          sonioxApiKey: 'example-key',
          sonioxRealtimeUrl: url('/refuse/429').toString(),
        ),
      );
      Object? error;
      try {
        await session.finish();
      } catch (e) {
        error = e;
      }
      expect(
        describeFailure(en, error!),
        en.failureProviderMessage('Daily limit reached.'),
      );
    });
  });
}

class _FakeSocket implements LiveSocket {
  final incoming = StreamController<dynamic>();
  final sent = <Object>[];

  @override
  Stream<dynamic> get stream => incoming.stream;

  @override
  void send(Object data) => sent.add(data);

  @override
  Future<void> close() async {}
}
