// settings-autosave T1 (was zh-hant-02 T1): the real MobileShell against an
// in-memory keychain, no Save button anywhere. A pick (Chinese output, a
// toggle) and a typed key are stored; a new shell on the same storage shows
// them and the next recording's pipeline uses them. A key typed and then left
// (tab switch, app to the background) is stored before the debounce ends.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shinsoku_mobile/app/mobile_shell.dart';
import 'package:shinsoku_mobile/features/record/record_view.dart';
import 'package:shinsoku_mobile/features/settings/settings_view.dart';
import 'package:shinsoku_mobile/services/active_profile.dart';
import 'package:shinsoku_mobile/services/provider_settings.dart';
import 'package:shinsoku_mobile/ui/ui.dart';

import '../model/scripted_pipeline.dart';
import '../support/l10n.dart';

const _secureStorage = MethodChannel(
  'plugins.it_nomads.com/flutter_secure_storage',
);

void main() {
  late Map<String, String> keychain;
  // S4: the keychain cannot be read (e.g. launched before first unlock).
  var failReads = false;

  setUp(() {
    failReads = false;
    keychain = {
      ProviderSettingsStore.keyFor('bailianApiKey'): 'example-stored-key',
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
          keychain[key!] = args['value'] as String;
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
      const MethodChannel('net.potafree.shinsoku/keyboard_bridge'),
      const MethodChannel('net.potafree.shinsoku/profiles'),
    ]) {
      messenger.setMockMethodCallHandler(channel, (_) async => null);
    }
    addTearDown(() {
      for (final channel in [
        _secureStorage,
        MethodChannelProfileGroupBridge.channel,
        const MethodChannel('net.potafree.shinsoku/keyboard_bridge'),
        const MethodChannel('net.potafree.shinsoku/profiles'),
      ]) {
        messenger.setMockMethodCallHandler(channel, null);
      }
    });
  });

  String? stored(String name) => keychain[ProviderSettingsStore.keyFor(name)];

  Widget app({List<ProviderSettings>? pipelineSettings}) => MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: buildSkTheme(Brightness.dark),
    home: MobileShell(
      pipelineFactory: (settings) {
        pipelineSettings?.add(settings);
        return ScriptedPipeline();
      },
    ),
  );

  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.text(en.tabSettings).last);
    await tester.pumpAndSettle();
  }

  Finder fieldWith(String text) => find.byWidgetPredicate(
    (w) => w is EditableText && w.controller.text == text,
    skipOffstage: false,
  );

  /// Scrolls to the stored key field and types [key] into it.
  Future<void> typeKey(WidgetTester tester, String key) async {
    final field = fieldWith('example-stored-key');
    await tester.scrollUntilVisible(
      field,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(field, key);
    await tester.pump();
  }

  Finder keyField() => find
      .descendant(
        of: find
            .ancestor(
              of: find.text(en.settingsApiKey),
              matching: find.byType(Column),
            )
            .first,
        matching: find.byType(EditableText),
      )
      .first;

  /// The text of the Bailian key field (scrolled into view; the list builds
  /// lazily).
  Future<String> shownKey(WidgetTester tester) async {
    final label = find.text(en.settingsApiKey);
    await tester.scrollUntilVisible(
      label,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    return tester.widget<EditableText>(keyField()).controller.text;
  }

  Future<void> tapPostProcessing(WidgetTester tester) async {
    final toggle = find.text(en.settingsPostProcessingTitle);
    await tester.scrollUntilVisible(
      toggle,
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
  }

  void phoneView(WidgetTester tester) {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('pick + type, no Save: stored, a new shell shows them, the next '
      'pipeline uses them', (tester) async {
    final semantics = tester.ensureSemantics();
    final pipelineSettings = <ProviderSettings>[];
    phoneView(tester);
    await tester.pumpWidget(app(pipelineSettings: pipelineSettings));
    await tester.pumpAndSettle();
    await openSettings(tester);
    // M07: the tier-B scene taps the row without scrolling, so it is on the
    // first Settings screen of a phone (above the tab bar).
    final row = find.byKey(const ValueKey('chinese-output-row'));
    expect(row.hitTestable(), findsOneWidget);
    expect(tester.getRect(row).bottom, lessThan(874 - 100));
    // The scene finds the row and the choice by these identifiers (M17).
    expect(find.bySemanticsIdentifier('settings.chinese-output'), findsOne);

    // Type a key and let typing stop.
    await typeKey(tester, 'example-typed-key ');
    expect(stored('bailianApiKey'), 'example-stored-key', reason: 'typing');
    await tester.pump(SettingsView.storeDelay);
    await tester.pumpAndSettle();
    expect(stored('bailianApiKey'), 'example-typed-key');

    // Pick Traditional (Taiwan): stored at once.
    await tester.scrollUntilVisible(
      row,
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.bySemanticsIdentifier('chinese-output.tw'), findsOne);
    await tester.tap(find.byKey(const ValueKey('chinese-output-tw')));
    await tester.pumpAndSettle();
    expect(stored('chineseOutput'), 'tw');
    // The form still shows the typed text (not reset by the store).
    expect(fieldWith('example-typed-key '), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);

    // A toggle: stored at once.
    final before = stored('textTransformEnabled');
    await tester.tap(find.text(en.settingsPostProcessingTitle));
    await tester.pumpAndSettle();
    expect(stored('textTransformEnabled'), isNot(before));
    final transform = stored('textTransformEnabled');

    // Record: the pipeline built now uses the stored settings.
    await tester.tap(find.text(en.tabRecord).last);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(RecordView),
        matching: find.byType(SkRecordButton),
      ),
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump();
    }
    expect(pipelineSettings, isNotEmpty);
    expect(pipelineSettings.last.chineseOutput, 'tw');
    expect(pipelineSettings.last.bailianApiKey, 'example-typed-key');
    semantics.dispose();

    // A new shell on the same storage (app relaunch) shows every value.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await openSettings(tester);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('chinese-output-row')),
        matching: find.text(en.settingsChineseOutputTaiwan),
      ),
      findsOneWidget,
    );
    expect(fieldWith('example-typed-key'), findsOneWidget);
    expect(stored('textTransformEnabled'), transform);
  });

  testWidgets('a key typed then left for Record is stored before the delay', (
    tester,
  ) async {
    phoneView(tester);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await openSettings(tester);
    await typeKey(tester, 'example-tab-key');
    await tester.tap(find.text(en.tabRecord).last);
    await tester.pump();
    expect(stored('bailianApiKey'), 'example-tab-key');
    await tester.pumpAndSettle();
  });

  testWidgets('a key typed then backgrounded is stored before the delay', (
    tester,
  ) async {
    phoneView(tester);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await openSettings(tester);
    await typeKey(tester, 'example-bg-key');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(stored('bailianApiKey'), 'example-bg-key');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  });

  // S4: a failed launch load never lets a change made on the defaults replace
  // the stored keys; once the keychain reads again, Settings shows the stored
  // values and later changes store normally.
  testWidgets('load failed: no store until read; a retry shows the stored '
      'values and drops that change', (tester) async {
    phoneView(tester);
    failReads = true;
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await openSettings(tester);
    Map<String, String> providerKeys() => {
      for (final e in keychain.entries)
        if (ProviderSettingsStore.isProviderKey(e.key)) e.key: e.value,
    };
    final writesBefore = providerKeys();

    // Still locked: refused, the snackbar says so, nothing written.
    await tapPostProcessing(tester);
    expect(providerKeys(), writesBefore);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(await shownKey(tester), isEmpty, reason: 'defaults shown');
    ScaffoldMessenger.of(
      tester.element(find.byType(SnackBar)),
    ).removeCurrentSnackBar();
    await tester.pumpAndSettle();

    // Readable again: the refused toggle is still in the form; the next flush
    // (app to the background) reads first, the change is dropped, and the
    // form now shows the stored values.
    failReads = false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(providerKeys(), writesBefore);
    expect(await shownKey(tester), 'example-stored-key');
    expect(stored('bailianApiKey'), 'example-stored-key');

    // Made on the loaded values: stored, the key kept.
    final before = stored('textTransformEnabled');
    await tapPostProcessing(tester);
    expect(stored('textTransformEnabled'), isNotNull);
    expect(stored('textTransformEnabled'), isNot(before));
    expect(stored('bailianApiKey'), 'example-stored-key');
  });

  testWidgets('load failed: resume reads again and Settings shows the values', (
    tester,
  ) async {
    phoneView(tester);
    failReads = true;
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await openSettings(tester);
    expect(await shownKey(tester), isEmpty);
    failReads = false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(await shownKey(tester), 'example-stored-key');
    // A change now is stored and keeps the key.
    await tapPostProcessing(tester);
    expect(stored('textTransformEnabled'), isNotNull);
    expect(stored('bailianApiKey'), 'example-stored-key');
  });
}
