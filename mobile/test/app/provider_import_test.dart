// provider-import-01 A2: a setup link opens the confirm sheet over the real
// MobileShell (in-memory keychain). Import stores exactly what the link
// names; Cancel stores nothing; a failed store keeps the old values; a key
// never appears in rendered text or Semantics; S4 refuses before the stored
// settings were read.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shinsoku_mobile/app/bridges.dart';
import 'package:shinsoku_mobile/app/mobile_shell.dart';
import 'package:shinsoku_mobile/features/settings/provider_import_sheet.dart';
import 'package:shinsoku_mobile/services/active_profile.dart';
import 'package:shinsoku_mobile/services/provider_settings.dart';
import 'package:shinsoku_mobile/services/transcription_service.dart';
import 'package:shinsoku_mobile/ui/ui.dart';

import '../model/scripted_pipeline.dart';
import '../support/l10n.dart';

const _secureStorage = MethodChannel(
  'plugins.it_nomads.com/flutter_secure_storage',
);

const _key = 'example-relay-secret-0042';
const _relaySoniox = 'wss://example-relay.net/soniox-rt/transcribe-websocket';

String _link(Map<String, Object?> json) =>
    'shinsoku://setup?c=${base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '')}';

final _full = _link({
  'v': 1,
  'label': 'Example relay',
  'asr': {'provider': 'soniox', 'url': _relaySoniox, 'key': _key},
  'polish': {
    'base': 'https://example-relay.net/dashscope/compatible-mode/v1',
    'key': _key,
    'model': 'qwen-flash',
  },
});

void main() {
  late Map<String, String> keychain;
  var failReads = false;

  /// Writes of this provider key fail (after the others went through).
  String? failWritesOf;

  setUp(() {
    failReads = false;
    failWritesOf = null;
    keychain = {
      ProviderSettingsStore.keyFor('bailianApiKey'): 'example-stored-key',
      ProviderSettingsStore.keyFor('speechProvider'): 'bailian',
    };
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_secureStorage, (call) async {
      final args = (call.arguments as Map?) ?? const {};
      final key = args['key'] as String?;
      switch (call.method) {
        case 'read':
          if (failReads && ProviderSettingsStore.isProviderKey(key!)) {
            throw PlatformException(code: '-25308', message: 'locked');
          }
          return keychain[key];
        case 'write':
          final value = args['value'] as String;
          if (failWritesOf != null &&
              key == ProviderSettingsStore.keyFor(failWritesOf!) &&
              value == _key) {
            throw PlatformException(code: '-34018', message: 'write failed');
          }
          keychain[key!] = value;
          return null;
        case 'containsKey':
          return keychain.containsKey(key);
        case 'delete':
          keychain.remove(key);
          return null;
        case 'readAll':
          return Map<String, String>.of(keychain);
      }
      return null;
    });
    for (final channel in [
      MethodChannelProfileGroupBridge.channel,
      DeepLinkBridge.channel,
      const MethodChannel('net.potafree.shinsoku/keyboard_bridge'),
      const MethodChannel('net.potafree.shinsoku/profiles'),
    ]) {
      messenger.setMockMethodCallHandler(channel, (_) async => null);
    }
    addTearDown(() {
      for (final channel in [
        _secureStorage,
        MethodChannelProfileGroupBridge.channel,
        DeepLinkBridge.channel,
        const MethodChannel('net.potafree.shinsoku/keyboard_bridge'),
        const MethodChannel('net.potafree.shinsoku/profiles'),
      ]) {
        messenger.setMockMethodCallHandler(channel, null);
      }
    });
  });

  String? stored(String name) => keychain[ProviderSettingsStore.keyFor(name)];

  Future<void> pumpShell(WidgetTester tester) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildSkTheme(Brightness.dark),
        home: MobileShell(pipelineFactory: (_) => ScriptedPipeline()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openUrl(WidgetTester tester, String url) async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      DeepLinkBridge.channel.name,
      const StandardMethodCodec().encodeMethodCall(MethodCall('openURL', url)),
      (_) {},
    );
    await tester.pumpAndSettle();
  }

  void expectNoKeyOnScreen(WidgetTester tester) {
    for (final element in find.byType(Text).evaluate()) {
      final text =
          (element.widget as Text).data ??
          (element.widget as Text).textSpan?.toPlainText() ??
          '';
      expect(text, isNot(contains(_key)));
    }
    for (final element in find.byType(RichText).evaluate()) {
      expect(
        (element.widget as RichText).text.toPlainText(),
        isNot(contains(_key)),
      );
    }
    final semantics = tester
        .binding
        .renderViews
        .first
        .owner!
        .semanticsOwner!
        .rootSemanticsNode!;
    void visit(SemanticsNode node) {
      final data = node.getSemanticsData();
      for (final s in [data.label, data.value, data.hint, data.tooltip]) {
        expect(s, isNot(contains(_key)));
      }
      node.visitChildren((child) {
        visit(child);
        return true;
      });
    }

    visit(semantics);
  }

  testWidgets('the sheet lists the changes; Cancel stores nothing', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpShell(tester);
    final before = Map<String, String>.of(keychain);
    await openUrl(tester, _full);
    expect(find.byType(ProviderImportSheet), findsOneWidget);
    expect(
      find.text(en.providerImportIntroFrom('Example relay')),
      findsOneWidget,
    );
    expect(find.text('Soniox · example-relay.net'), findsOneWidget);
    expect(find.text('qwen-flash · example-relay.net'), findsOneWidget);
    expect(find.text(en.providerImportKeyReplaced), findsNWidgets(2));
    expectNoKeyOnScreen(tester);

    await tester.tap(find.byKey(const ValueKey('import-cancel')));
    await tester.pumpAndSettle();
    expect(find.byType(ProviderImportSheet), findsNothing);
    expect(keychain, before);
    handle.dispose();
  });

  testWidgets('Add and use stores exactly the named fields; Settings shows the '
      'host with Reset', (tester) async {
    await pumpShell(tester);
    final before = Map<String, String>.of(keychain);
    await openUrl(tester, _full);
    await tester.tap(find.byKey(const ValueKey('import-confirm')));
    await tester.pumpAndSettle();
    expect(
      find.text(en.providerConfigSwitched('Example relay')),
      findsOneWidget,
    );

    final changed = {
      for (final e in keychain.entries)
        if (before[e.key] != e.value) e.key,
    };
    // The first store writes every setting; the link names these values.
    expect(stored('speechProvider'), 'soniox');
    expect(stored('sonioxRealtimeUrl'), _relaySoniox);
    expect(stored('sonioxApiKey'), _key);
    expect(stored('polishPreset'), 'custom');
    expect(
      stored('polishApiBase'),
      'https://example-relay.net/dashscope/compatible-mode/v1',
    );
    expect(stored('polishApiKey'), _key);
    expect(stored('polishModel'), 'qwen-flash');
    // Not named: kept.
    expect(stored('bailianApiKey'), 'example-stored-key');
    expect(stored('bailianRealtimeUrl'), defaultBailianRealtimeUrl);
    expect(stored('sonioxModel'), ProviderSettings.defaults().sonioxModel);
    final defaults = ProviderSettings.defaults().storageValues;
    for (final key in changed) {
      // provider-configs-01: the new configuration (checked in
      // provider_configs_test.dart).
      if (!ProviderSettingsStore.isProviderKey(key)) continue;
      final name = key.substring(ProviderSettingsStore.keyFor('').length);
      if ({
        'speechProvider',
        'sonioxRealtimeUrl',
        'sonioxApiKey',
        'polishPreset',
        'polishApiBase',
        'polishApiKey',
        'polishModel',
      }.contains(name)) {
        continue;
      }
      // Anything else written is the value it already had (default).
      expect(keychain[key], defaults[name], reason: name);
    }

    // Settings (selected after Import) shows the relay host with Reset.
    final row = find.byKey(const ValueKey('settings-server-row'));
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.descendant(of: row, matching: find.text('example-relay.net')),
      findsOneWidget,
    );
    final reset = find.byKey(const ValueKey('settings-server-reset'));
    await tester.scrollUntilVisible(
      reset,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(reset);
    await tester.pumpAndSettle();
    expect(stored('sonioxRealtimeUrl'), defaultSonioxRealtimeUrl);
    expect(find.byKey(const ValueKey('settings-server-row')), findsNothing);
  });

  testWidgets('a failed store keeps the old values and says so', (
    tester,
  ) async {
    await pumpShell(tester);
    final before = Map<String, String>.of(keychain);
    failWritesOf = 'polishApiKey';
    await openUrl(tester, _full);
    await tester.tap(find.byKey(const ValueKey('import-confirm')));
    await tester.pumpAndSettle();
    expect(find.text(en.providerImportFailed), findsOneWidget);
    expect(stored('speechProvider'), 'bailian');
    expect(stored('sonioxApiKey'), isNot(_key));
    expect(stored('sonioxRealtimeUrl'), isNot(_relaySoniox));
    expect(
      stored('bailianApiKey'),
      before[ProviderSettingsStore.keyFor('bailianApiKey')],
    );
  });

  testWidgets('a refused link says why and changes nothing', (tester) async {
    await pumpShell(tester);
    final before = Map<String, String>.of(keychain);
    await openUrl(
      tester,
      _link({
        'v': 1,
        'asr': {'provider': 'soniox', 'url': 'ws://example-relay.net/x'},
      }),
    );
    expect(find.byType(ProviderImportSheet), findsNothing);
    expect(find.text(en.providerImportInsecure), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await openUrl(
      tester,
      _link({
        'v': 2,
        'asr': {'provider': 'soniox'},
      }),
    );
    expect(find.text(en.providerImportNewer), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await openUrl(tester, 'shinsoku://setup?c=not-a-link');
    expect(find.text(en.providerImportInvalid), findsOneWidget);
    expect(keychain, before);
  });

  testWidgets('S4: settings not readable → refused, nothing stored', (
    tester,
  ) async {
    failReads = true;
    await pumpShell(tester);
    final before = Map<String, String>.of(keychain);
    await openUrl(tester, _full);
    expect(find.byType(ProviderImportSheet), findsNothing);
    expect(find.text(en.providerImportNotLoaded), findsOneWidget);
    expect(keychain, before);

    // Readable again: the same link opens the sheet.
    failReads = false;
    await openUrl(tester, _full);
    expect(find.byType(ProviderImportSheet), findsOneWidget);
  });

  group('r2: Paste setup link', () {
    late List<String?> clipboard;
    var reads = 0;

    setUp(() {
      // This build's scheme, as the iOS host reports it.
      DeepLinkBridge.resetScheme();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            DeepLinkBridge.channel,
            (call) async => call.method == 'scheme' ? 'shinsoku' : null,
          );
      addTearDown(DeepLinkBridge.resetScheme);
      clipboard = [null];
      reads = 0;
      tester() =>
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      tester().setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.getData') {
          reads++;
          final text = clipboard.single;
          return text == null ? null : {'text': text};
        }
        return null;
      });
      addTearDown(
        () => tester().setMockMethodCallHandler(SystemChannels.platform, null),
      );
    });

    Future<void> tapPaste(WidgetTester tester) async {
      final row = find.byKey(const ValueKey('settings-paste-setup'));
      await tester.tap(find.text(en.tabSettings).last);
      await tester.pumpAndSettle();
      // Back to the top (after an import Settings is scrolled further down).
      final page = find.byType(Scrollable).first;
      tester.state<ScrollableState>(page).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(row, 200, scrollable: page);
      await tester.pumpAndSettle();
      expect(reads, 0, reason: 'the clipboard is read only on the tap');
      await tester.tap(row);
      await tester.pumpAndSettle();
    }

    testWidgets('a link inside a chat message opens the confirm sheet; '
        'nothing stored until Import', (tester) async {
      await pumpShell(tester);
      final before = Map<String, String>.of(keychain);
      clipboard = ['Setup for Shinsoku:\n$_full 打开它就行。\n'];
      await tapPaste(tester);
      expect(reads, 1);
      expect(find.byType(ProviderImportSheet), findsOneWidget);
      expect(find.text('Soniox · example-relay.net'), findsOneWidget);
      expect(keychain, before);
      await tester.tap(find.byKey(const ValueKey('import-confirm')));
      await tester.pumpAndSettle();
      expect(
        find.text(en.providerConfigSwitched('Example relay')),
        findsOneWidget,
      );
      expect(stored('sonioxApiKey'), _key);
      expect(stored('sonioxRealtimeUrl'), _relaySoniox);

      // A second tap with the same link is not dropped as a repeat.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      reads = 0;
      await tapPaste(tester);
      expect(find.byType(ProviderImportSheet), findsOneWidget);
    });

    testWidgets('no setup link → a message, nothing stored', (tester) async {
      await pumpShell(tester);
      final before = Map<String, String>.of(keychain);
      for (final text in [
        null,
        'see https://example-relay.net/s/abc#xyz',
        'otherapp://setup?c=abc',
      ]) {
        clipboard = [text];
        reads = 0;
        await tapPaste(tester);
        expect(find.byType(ProviderImportSheet), findsNothing);
        expect(find.text(en.providerPasteNone), findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
      }
      expect(keychain, before);
    });
  });
}
