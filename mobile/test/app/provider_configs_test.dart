// provider-configs-01 A2 over the real MobileShell (in-memory keychain): the
// configurations page, switching (C2), a setup link adding a configuration
// instead of overwriting (My configuration keeps its keys), Add only, the
// Update path, autosave following the active entry (C1), rename / delete,
// the draft source line, and no key in any rendered text or Semantics.
import 'dart:convert';
import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shinsoku_mobile/app/bridges.dart';
import 'package:shinsoku_mobile/app/mobile_shell.dart';
import 'package:shinsoku_mobile/features/drafts/drafts_view.dart';
import 'package:shinsoku_mobile/features/record/record_view.dart';
import 'package:shinsoku_mobile/features/settings/provider_configs_page.dart';
import 'package:shinsoku_mobile/features/settings/provider_import_sheet.dart';
import 'package:shinsoku_mobile/services/active_profile.dart';
import 'package:shinsoku_mobile/services/drafts.dart';
import 'package:shinsoku_mobile/services/provider_configs.dart';
import 'package:shinsoku_mobile/services/provider_settings.dart';
import 'package:shinsoku_mobile/services/region_defaults.dart';
import 'package:shinsoku_mobile/services/transcription_service.dart';
import 'package:shinsoku_mobile/ui/ui.dart';

import '../support/l10n.dart';

const _secureStorage = MethodChannel(
  'plugins.it_nomads.com/flutter_secure_storage',
);

const _ownKey = 'example-own-key-7781';
const _key = 'example-relay-secret-0042';
const _newKey = 'example-relay-secret-0099';
const _relaySoniox = 'wss://example-relay.net/soniox-rt/transcribe-websocket';

String _link(Map<String, Object?> json) =>
    'shinsoku://setup?c=${base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '')}';

String _relayLink(String key) => _link({
  'v': 1,
  'label': 'Example relay',
  'asr': {'provider': 'soniox', 'url': _relaySoniox, 'key': key},
});

class _Capture implements DebugCapture {
  @override
  Future<void> start() async {}

  @override
  Future<String> stop() async => 'Take one.';
}

void main() {
  late Map<String, String> keychain;

  /// Writes of this provider key with this value fail.
  ({String name, String value})? failWrite;

  setUp(() {
    failWrite = null;
    keychain = {
      ProviderSettingsStore.keyFor('bailianApiKey'): _ownKey,
      ProviderSettingsStore.keyFor('speechProvider'): 'bailian',
    };
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_secureStorage, (call) async {
      final args = (call.arguments as Map?) ?? const {};
      final key = args['key'] as String?;
      switch (call.method) {
        case 'read':
          return keychain[key];
        case 'write':
          final value = args['value'] as String;
          final fail = failWrite;
          if (fail != null &&
              key == ProviderSettingsStore.keyFor(fail.name) &&
              value == fail.value) {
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
    final channels = [
      MethodChannelProfileGroupBridge.channel,
      DeepLinkBridge.channel,
      const MethodChannel('net.potafree.shinsoku/keyboard_bridge'),
      const MethodChannel('net.potafree.shinsoku/profiles'),
    ];
    for (final channel in channels) {
      messenger.setMockMethodCallHandler(channel, (_) async => null);
    }
    addTearDown(() {
      for (final channel in [_secureStorage, ...channels]) {
        messenger.setMockMethodCallHandler(channel, null);
      }
    });
  });

  String? stored(String name) => keychain[ProviderSettingsStore.keyFor(name)];

  /// The stored list: entries (name, values) and the active id.
  ({List<Map<String, Object?>> entries, String active}) storedList() => (
    entries: [
      for (final e
          in jsonDecode(keychain[ProviderConfigStore.listKey]!) as List)
        e as Map<String, Object?>,
    ],
    active: keychain[ProviderConfigStore.activeKey]!,
  );

  Map<String, Object?> valuesOf(Map<String, Object?> entry) =>
      entry['values']! as Map<String, Object?>;

  Future<void> pumpShell(WidgetTester tester, {DebugCapture? capture}) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildSkTheme(Brightness.dark),
        home: MobileShell(debugCapture: capture),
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

  Future<void> import(
    WidgetTester tester,
    String url,
    ValueKey<String> button,
  ) async {
    await openUrl(tester, url);
    expect(find.byType(ProviderImportSheet), findsOneWidget);
    await tester.tap(find.byKey(button));
    await tester.pumpAndSettle();
    // The same link within 10 s is a repeat delivery; let it pass.
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
  }

  Future<void> openConfigs(WidgetTester tester) async {
    await tester.tap(
      find.descendant(
        of: find.byType(SkTabBar),
        matching: find.text(en.tabSettings),
      ),
    );
    await tester.pumpAndSettle();
    final page = find.byType(Scrollable).first;
    tester.state<ScrollableState>(page).position.jumpTo(0);
    await tester.pumpAndSettle();
    final row = find.byKey(const ValueKey('settings-configs'));
    await tester.scrollUntilVisible(row, 150, scrollable: page);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.byType(ProviderConfigsPage), findsOneWidget);
  }

  Finder entryRow(String name) =>
      find.ancestor(of: find.text(name), matching: find.byType(SkListRow));

  bool isActive(WidgetTester tester, String name) =>
      tester.widget<SkListRow>(entryRow(name).first).selected;

  void expectNoKeyOnScreen(WidgetTester tester) {
    for (final key in [_ownKey, _key, _newKey]) {
      for (final element in find.byType(RichText).evaluate()) {
        expect(
          (element.widget as RichText).text.toPlainText(),
          isNot(contains(key)),
        );
      }
      final root = tester
          .binding
          .renderViews
          .first
          .owner!
          .semanticsOwner!
          .rootSemanticsNode!;
      void visit(SemanticsNode node) {
        final data = node.getSemanticsData();
        for (final s in [data.label, data.value, data.hint, data.tooltip]) {
          expect(s, isNot(contains(key)));
        }
        node.visitChildren((child) {
          visit(child);
          return true;
        });
      }

      visit(root);
    }
  }

  testWidgets('first launch: one "My configuration" from the stored '
      'settings; the row shows it', (tester) async {
    await pumpShell(tester);
    final list = storedList();
    expect(list.entries, hasLength(1));
    expect(list.entries.single['name'], '');
    expect(valuesOf(list.entries.single)['bailianApiKey'], _ownKey);
    expect(list.active, list.entries.single['id']);
    await openConfigs(tester);
    expect(find.text(en.providerConfigDefaultName), findsOneWidget);
    expect(isActive(tester, en.providerConfigDefaultName), isTrue);
  });

  testWidgets('Add and use adds a configuration (My configuration keeps its '
      'key); switching back restores it; no key on screen', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpShell(tester);
    await openUrl(tester, _relayLink(_key));
    expect(find.text(en.providerImportAddAndUse), findsOneWidget);
    expect(find.text(en.providerImportAddOnly), findsOneWidget);
    expect(
      find.text(en.providerImportAddsConfig('Example relay')),
      findsOneWidget,
    );
    expectNoKeyOnScreen(tester);
    await tester.tap(find.byKey(const ValueKey('import-confirm')));
    await tester.pumpAndSettle();
    expect(
      find.text(en.providerConfigSwitched('Example relay')),
      findsOneWidget,
    );

    // Live: the link's values.
    expect(stored('speechProvider'), 'soniox');
    expect(stored('sonioxApiKey'), _key);
    expect(stored('sonioxRealtimeUrl'), _relaySoniox);
    // The list: My configuration kept its own key; the new one is active.
    var list = storedList();
    expect(list.entries, hasLength(2));
    final mine = list.entries.first;
    final relay = list.entries.last;
    expect(valuesOf(mine)['bailianApiKey'], _ownKey);
    expect(valuesOf(mine)['speechProvider'], 'bailian');
    expect(valuesOf(mine)['sonioxApiKey'], '');
    expect(relay['name'], 'Example relay');
    expect(relay['origin'], 'link');
    expect(relay['host'], 'example-relay.net');
    expect(valuesOf(relay)['sonioxApiKey'], _key);
    expect(list.active, relay['id']);

    await openConfigs(tester);
    expect(isActive(tester, 'Example relay'), isTrue);
    expect(isActive(tester, en.providerConfigDefaultName), isFalse);
    expect(find.text('Soniox · example-relay.net'), findsOneWidget);
    expectNoKeyOnScreen(tester);

    // Switch back (C2): the live settings are My configuration again.
    await tester.tap(find.text(en.providerConfigDefaultName));
    await tester.pumpAndSettle();
    expect(
      find.text(en.providerConfigSwitched(en.providerConfigDefaultName)),
      findsOneWidget,
    );
    expect(stored('speechProvider'), 'bailian');
    expect(stored('bailianApiKey'), _ownKey);
    expect(stored('sonioxApiKey'), '');
    expect(stored('sonioxRealtimeUrl'), defaultSonioxRealtimeUrl);
    list = storedList();
    expect(list.active, mine['id']);
    expect(isActive(tester, en.providerConfigDefaultName), isTrue);
    // Settings shows the switched values (no relay server row).
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('settings-server-row')), findsNothing);
    semantics.dispose();
  });

  testWidgets('Add only adds without switching', (tester) async {
    await pumpShell(tester);
    final liveBefore = {
      for (final e in keychain.entries)
        if (ProviderSettingsStore.isProviderKey(e.key)) e.key: e.value,
    };
    await openUrl(tester, _relayLink(_key));
    await tester.tap(find.byKey(const ValueKey('import-add-only')));
    await tester.pumpAndSettle();
    expect(find.text(en.providerImportAdded('Example relay')), findsOneWidget);
    for (final MapEntry(:key, :value) in liveBefore.entries) {
      expect(keychain[key], value, reason: key);
    }
    final list = storedList();
    expect(list.entries, hasLength(2));
    expect(list.active, list.entries.first['id']);
    expect(valuesOf(list.entries.last)['sonioxApiKey'], _key);
  });

  testWidgets('the same source again offers Update: values replaced, no '
      'duplicate, switched to it', (tester) async {
    await pumpShell(tester);
    await import(tester, _relayLink(_key), const ValueKey('import-add-only'));
    await openUrl(tester, _relayLink(_newKey));
    expect(find.text(en.providerImportUpdate), findsOneWidget);
    expect(find.byKey(const ValueKey('import-add-only')), findsNothing);
    expect(
      find.text(en.providerImportUpdatesConfig('Example relay')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('import-confirm')));
    await tester.pumpAndSettle();
    final list = storedList();
    expect(list.entries, hasLength(2));
    expect(valuesOf(list.entries.last)['sonioxApiKey'], _newKey);
    expect(valuesOf(list.entries.first)['bailianApiKey'], _ownKey);
    expect(list.active, list.entries.last['id']);
    expect(stored('sonioxApiKey'), _newKey);
  });

  testWidgets('a failed switch keeps the previous configuration in use', (
    tester,
  ) async {
    await pumpShell(tester);
    await import(tester, _relayLink(_key), const ValueKey('import-add-only'));
    final before = Map.of(keychain);
    failWrite = (name: 'sonioxApiKey', value: _key);
    await openConfigs(tester);
    await tester.tap(find.text('Example relay'));
    await tester.pumpAndSettle();
    expect(
      find.text(en.providerConfigSwitchFailed(en.providerConfigDefaultName)),
      findsOneWidget,
    );
    // The rollback writes every item back (absent ones as their default).
    final defaults = ProviderSettings.defaults().storageValues;
    for (final MapEntry(:key, :value) in keychain.entries) {
      final provider = ProviderSettingsStore.isProviderKey(key);
      final name = provider
          ? key.substring(ProviderSettingsStore.keyFor('').length)
          : key;
      expect(
        value,
        before[key] ?? (provider ? defaults[name] : null),
        reason: key,
      );
    }
    expect(isActive(tester, en.providerConfigDefaultName), isTrue);
  });

  testWidgets('C1: an edit in Settings updates the configuration in use', (
    tester,
  ) async {
    await pumpShell(tester);
    await import(tester, _relayLink(_key), const ValueKey('import-confirm'));
    // Settings is selected; the Soniox key field is the first secret field.
    final field = find.byWidgetPredicate(
      (w) => w is TextField && w.controller?.text == _key,
    );
    await tester.scrollUntilVisible(
      field,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(field, _newKey);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(stored('sonioxApiKey'), _newKey);
    final list = storedList();
    expect(valuesOf(list.entries.last)['sonioxApiKey'], _newKey);
    expect(valuesOf(list.entries.first)['bailianApiKey'], _ownKey);
  });

  testWidgets('rename any entry; delete only one not in use', (tester) async {
    await pumpShell(tester);
    await import(tester, _relayLink(_key), const ValueKey('import-add-only'));
    await openConfigs(tester);
    final list = storedList();
    final mineId = list.entries.first['id']! as String;
    final relayId = list.entries.last['id']! as String;

    // The active one: Rename, no Delete.
    await tester.tap(find.byKey(ValueKey('config-options-$mineId')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('config-delete')), findsNothing);
    expect(find.text(en.providerConfigInUseNote), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('config-rename')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('config-rename-field')),
      'Home keys',
    );
    await tester.tap(find.byKey(const ValueKey('config-rename-save')));
    await tester.pumpAndSettle();
    expect(find.text('Home keys'), findsOneWidget);
    expect(storedList().entries.first['name'], 'Home keys');

    // The other one: Delete after a confirmation.
    await tester.tap(find.byKey(ValueKey('config-options-$relayId')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('config-delete')));
    await tester.pumpAndSettle();
    expect(
      find.text(en.providerConfigDeleteMessage('Example relay')),
      findsOneWidget,
    );
    await tester.tap(find.text(en.commonDelete).last);
    await tester.pumpAndSettle();
    expect(find.text('Example relay'), findsNothing);
    expect(storedList().entries, hasLength(1));
    expect(storedList().active, mineId);
    expect(stored('bailianApiKey'), _ownKey);
  });

  testWidgets('each row is one semantics node: identifier, label, selected '
      '(scenes find it, M17)', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpShell(tester);
    await import(tester, _relayLink(_key), const ValueKey('import-add-only'));
    await openConfigs(tester);
    final root = tester
        .binding
        .renderViews
        .first
        .owner!
        .semanticsOwner!
        .rootSemanticsNode!;
    final rows = <SemanticsData>[];
    void visit(SemanticsNode node) {
      final data = node.getSemanticsData();
      if (data.identifier == 'configs.entry') rows.add(data);
      node.visitChildren((child) {
        visit(child);
        return true;
      });
    }

    visit(root);
    expect(rows, hasLength(2));
    final mine = rows.firstWhere(
      (d) => d.label.contains(en.providerConfigDefaultName),
    );
    final relay = rows.firstWhere((d) => d.label.contains('Example relay'));
    expect(relay.label, contains('example-relay.net'));
    expect(mine.flagsCollection.isSelected, Tristate.isTrue);
    expect(relay.flagsCollection.isSelected, isNot(Tristate.isTrue));
    for (final row in rows) {
      expect(row.flagsCollection.isButton, isTrue);
      expect(row.flagsCollection.isEnabled, Tristate.isTrue);
    }
    handle.dispose();
  });

  testWidgets('settings/service-configs opens the page (scenes)', (
    tester,
  ) async {
    await pumpShell(tester);
    await openUrl(tester, 'shinsoku://settings/service-configs');
    expect(find.byType(ProviderConfigsPage), findsOneWidget);
    expect(find.text(en.providerConfigDefaultName), findsOneWidget);
  });

  testWidgets('a new draft shows its configuration and provider', (
    tester,
  ) async {
    await pumpShell(tester, capture: _Capture());
    for (var i = 0; i < 2; i++) {
      await tester.tap(
        find.descendant(
          of: find.byType(RecordView),
          matching: find.byType(SkRecordButton),
        ),
      );
      await tester.pump();
      await tester.pump();
    }
    await tester.pumpAndSettle();
    final row = tester.widget<DraftRow>(
      find.byType(DraftRow, skipOffstage: false).first,
    );
    expect(row.draft.configName, en.providerConfigDefaultName);
    expect(row.draft.recognitionProvider, speechProviderBailian);
    expect(
      draftCaptionDetail(en, row.draft),
      '${en.providerConfigDefaultName} · Bailian',
    );
    // One caption line: the time, then the configuration and provider.
    expect(
      find.textContaining(
        '· ${en.providerConfigDefaultName} · Bailian',
        skipOffstage: false,
      ),
      findsWidgets,
    );
    // Older drafts (no configuration) keep what they showed before.
    expect(
      draftCaptionDetail(
        en,
        DraftEntry(
          text: 'x',
          profileName: 'Bailian',
          createdAt: DateTime(2026),
        ),
      ),
      'Bailian',
    );
  });
}
