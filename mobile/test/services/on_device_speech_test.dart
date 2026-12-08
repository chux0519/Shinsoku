// kb-inline-01 K8: iOS on-device recognition in the app — the locale rule
// (same as the keyboard's Swift `OnDeviceSpeech.preferredLocaleId`), the live
// session over the platform channel, and Settings › "On this iPhone".
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shinsoku_mobile/features/settings/on_device_row.dart';
import 'package:shinsoku_mobile/l10n/l10n.dart';
import 'package:shinsoku_mobile/services/live_transcript.dart';
import 'package:shinsoku_mobile/services/on_device_speech.dart';
import 'package:shinsoku_mobile/services/provider_settings.dart';
import 'package:shinsoku_mobile/services/region_defaults.dart';
import 'package:shinsoku_mobile/services/transcription_service.dart';
import 'package:shinsoku_mobile/services/voice_profiles.dart';
import 'package:shinsoku_mobile/ui/ui.dart';

import '../support/l10n.dart' show en;

const _channel = MethodChannel(OnDeviceSpeech.channelName);

ProviderSettings _settings(
  String provider, {
  List<String> soniox = const [],
  String bailian = '',
}) => ProviderSettings.defaults().copyWith(
  speechProvider: provider,
  sonioxLanguageHints: soniox,
  bailianLanguageHint: bailian,
);

/// Records calls; answers `status` / `install` from [answers].
class _Platform {
  _Platform(this.answers) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          calls.add(call);
          final answer = answers[call.method];
          return answer is Function ? answer(call) : answer;
        });
  }

  final Map<String, Object?> answers;
  final calls = <MethodCall>[];

  List<String> get methods => [for (final c in calls) c.method];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  group('onDeviceLocaleId (decision 4)', () {
    test('first hint of the active provider, else the device', () {
      expect(
        onDeviceLocaleId(_settings('soniox', soniox: ['ja', 'en']), ['de-DE']),
        'ja',
      );
      expect(
        onDeviceLocaleId(_settings('bailian', bailian: 'zh'), ['de-DE']),
        'zh',
      );
      expect(onDeviceLocaleId(_settings('bailian'), ['de_de']), 'de-DE');
      expect(
        onDeviceLocaleId(
          _settings(speechProviderOnDevice, soniox: [' '], bailian: 'ko'),
          ['en-US'],
        ),
        'ko',
      );
      expect(onDeviceLocaleId(_settings(speechProviderOnDevice), []), 'en-US');
    });

    test('normalize', () {
      expect(normalizeLocaleId('zh_hant_tw'), 'zh-Hant-TW');
      expect(normalizeLocaleId('EN-us'), 'en-US');
      expect(normalizeLocaleId(''), '');
    });
  });

  test('on-device needs no key and streams live', () {
    final s = _settings(speechProviderOnDevice);
    expect(s.activeProviderConfigured, isTrue);
    expect(RealTranscriptionService(settings: s).streamsLive, isTrue);
  });

  group('OnDeviceLiveSession', () {
    test('volatile replaces pending, final appends; done → text', () async {
      final platform = _Platform({});
      final speech = OnDeviceSpeech(channel: _channel);
      final updates = <LiveTranscript>[];
      final session = await speech.startLive('en-US', onUpdate: updates.add);
      session.addPcm(Uint8List(320));
      Future<void> event(String type, [String text = '']) => speech.receive(
        MethodCall('event', {'session': 1, 'type': type, 'text': text}),
      );
      await event('partial', 'Hel');
      await event('partial', 'Hello wor');
      await event('final', 'Hello world.');
      await event('partial', ' Next');
      expect(session.current.committed, 'Hello world.');
      expect(session.current.pending, ' Next');
      final result = session.finish();
      await event('final', ' Next one.');
      await event('done');
      expect((await result).text, 'Hello world. Next one.');
      expect((await result).provider, speechProviderOnDevice);
      expect(platform.methods, ['start', 'audio', 'finish']);
      expect(platform.calls.first.arguments, {'session': 1, 'locale': 'en-US'});
      expect(updates.last.text, 'Hello world. Next one.');
      // Events for other sessions are ignored.
      await speech.receive(
        const MethodCall('event', {'session': 9, 'type': 'final'}),
      );
    });

    test('failed → finish throws, words heard stay in current', () async {
      _Platform({});
      final speech = OnDeviceSpeech(channel: _channel);
      final session = await speech.startLive('ja-JP');
      await speech.receive(
        const MethodCall('event', {
          'session': 1,
          'type': 'final',
          'text': 'こんにちは',
        }),
      );
      await speech.receive(
        const MethodCall('event', {
          'session': 1,
          'type': 'failed',
          'failure': 'not_installed',
        }),
      );
      expect(session.current.phase, LivePhase.failed);
      expect(session.current.committed, 'こんにちは');
      await expectLater(session.finish(), throwsStateError);
    });

    test('close before done cancels on the platform', () async {
      final platform = _Platform({});
      final speech = OnDeviceSpeech(channel: _channel);
      final session = await speech.startLive('en-US');
      await session.close();
      expect(platform.methods, ['start', 'cancel']);
    });
  });

  test('status: no plugin / not supported → needs iOS 26', () async {
    _Platform({
      'status': {'supported': false, 'status': 'unavailable'},
    });
    expect(
      await OnDeviceSpeech(channel: _channel).status('en-US'),
      OnDeviceState.needsIos26,
    );
    _Platform({
      'status': {'supported': true, 'status': 'not_installed'},
    });
    expect(
      await OnDeviceSpeech(channel: _channel).status('en-US'),
      OnDeviceState.notInstalled,
    );
  });

  group('K8 offline route in the app (decision 2)', () {
    test('liveRoute: chosen, offline + ready, otherwise cloud', () {
      expect(
        liveRoute(provider: 'ondevice', offline: false, onDeviceReady: false),
        LiveRoute.onDevice,
      );
      expect(
        liveRoute(provider: 'soniox', offline: true, onDeviceReady: true),
        LiveRoute.onDeviceOffline,
      );
      expect(
        liveRoute(provider: 'bailian', offline: true, onDeviceReady: false),
        LiveRoute.cloud,
      );
      expect(
        liveRoute(provider: 'soniox', offline: false, onDeviceReady: true),
        LiveRoute.cloud,
      );
    });

    test(
      'routeFor asks the platform: offline + installed → on-device',
      () async {
        final platform = _Platform({
          'offline': true,
          'status': {'supported': true, 'status': 'installed'},
        });
        final speech = OnDeviceSpeech(channel: _channel);
        expect(
          await speech.routeFor(_settings('soniox', soniox: ['en'])),
          LiveRoute.onDeviceOffline,
        );
        expect(platform.calls.last.arguments, {'locale': 'en'});
        platform.answers['status'] = {
          'supported': true,
          'status': 'not_installed',
        };
        expect(await speech.routeFor(_settings('soniox')), LiveRoute.cloud);
        platform.answers['offline'] = false;
        platform.calls.clear();
        expect(await speech.routeFor(_settings('bailian')), LiveRoute.cloud);
        expect(platform.methods, ['offline']); // online: no status asked
      },
    );

    test('no saved key: blocked online, allowed offline with the language '
        '(the key matters only on the cloud route)', () async {
      final platform = _Platform({
        'offline': false,
        'status': {'supported': true, 'status': 'installed'},
      });
      final speech = OnDeviceSpeech(channel: _channel);
      final noKey = _settings('soniox');
      expect(noKey.activeProviderConfigured, isFalse);
      expect(await speech.canStart(noKey), isFalse);
      platform.answers['offline'] = true;
      expect(await speech.canStart(noKey), isTrue);
      platform.answers['status'] = {
        'supported': true,
        'status': 'not_installed',
      };
      expect(await speech.canStart(noKey), isFalse);
      // A saved key never asks the platform.
      platform.calls.clear();
      expect(
        await speech.canStart(noKey.copyWith(sonioxApiKey: 'example-key')),
        isTrue,
      );
      expect(platform.calls, isEmpty);
    });

    test('offline route without a saved key starts on the device', () async {
      final platform = _Platform({});
      OnDeviceSpeech.instance = OnDeviceSpeech(channel: _channel);
      final service = RealTranscriptionService(settings: _settings('bailian'))
        ..offlineOnDevice = true;
      final session = await service.startLiveSession();
      expect(session.provider, speechProviderOnDevice);
      expect(platform.methods, ['start']);
      await session.close();
    });

    test(
      'cloud provider offline → on-device session, never polished',
      () async {
        final platform = _Platform({});
        final speech = OnDeviceSpeech(channel: _channel);
        OnDeviceSpeech.instance = speech;
        var polishCalls = 0;
        final service = RealTranscriptionService(
          settings: _settings('soniox').copyWith(
            sonioxApiKey: 'example-key',
            bailianApiKey: 'example-key',
            textTransformEnabled: true,
          ),
          httpClient: () {
            polishCalls++;
            throw StateError('no network');
          },
        )..offlineOnDevice = true;
        expect(service.streamsLive, isTrue);
        final session = await service.startLiveSession();
        expect(session.provider, speechProviderOnDevice);
        final result = service.finishLiveSession(
          session: session,
          profile: defaultVoiceProfiles.first,
        );
        await speech.receive(
          const MethodCall('event', {
            'session': 1,
            'type': 'final',
            'text': 'Offline words.',
          }),
        );
        await speech.receive(
          const MethodCall('event', {'session': 1, 'type': 'done'}),
        );
        final text = (await result).text;
        expect(text.trim(), 'Offline words.');
        expect(polishCalls, 0);
        expect(platform.methods, ['start', 'finish']);
      },
    );
  });

  group('OnDeviceRow', () {
    Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
      MaterialApp(
        theme: buildSkTheme(Brightness.dark),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: ListView(children: [child])),
      ),
    );

    SkSwitch toggle(WidgetTester tester) =>
        tester.widget<SkSwitch>(find.byType(SkSwitch));

    testWidgets('below iOS 26: disabled with "Needs iOS 26"', (tester) async {
      await pump(
        tester,
        OnDeviceRow(
          selected: false,
          onChanged: (_) {},
          localeId: 'en-US',
          polishKeyPresent: false,
          preview: OnDeviceState.needsIos26,
        ),
      );
      expect(find.text(en.settingsOnDeviceTitle), findsOneWidget);
      expect(find.text(en.settingsOnDeviceNeedsIos26), findsOneWidget);
      expect(toggle(tester).onChanged, isNull);
    });

    testWidgets('selected, not downloaded → Download installs', (tester) async {
      final platform = _Platform({
        'status': {'supported': true, 'status': 'not_installed'},
        'install': 'installed',
        'name': 'English (US)',
      });
      await pump(
        tester,
        OnDeviceRow(
          selected: true,
          onChanged: (_) {},
          localeId: 'en-US',
          polishKeyPresent: true,
          speech: OnDeviceSpeech(channel: _channel),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(en.settingsOnDeviceNeedsDownload('English (US)')),
        findsOneWidget,
      );
      expect(find.text(en.settingsOnDeviceDownloadHint), findsOneWidget);
      await tester.tap(find.text(en.settingsOnDeviceDownload));
      await tester.pumpAndSettle();
      expect(platform.methods, ['status', 'name', 'install']);
      expect(
        find.text(en.settingsOnDeviceReady('English (US)')),
        findsOneWidget,
      );
      expect(find.text(en.settingsOnDeviceDownload), findsNothing);
    });

    testWidgets('installed without a Bailian key: says no polishing', (
      tester,
    ) async {
      await pump(
        tester,
        OnDeviceRow(
          selected: true,
          onChanged: (_) {},
          localeId: 'en-US',
          polishKeyPresent: false,
          preview: OnDeviceState.installed,
        ),
      );
      expect(find.text(en.settingsOnDeviceNoPolish), findsOneWidget);
      expect(toggle(tester).onChanged, isNotNull);
    });
  });
}
