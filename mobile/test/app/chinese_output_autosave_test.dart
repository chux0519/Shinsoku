// zh-hant-02 T1: the real MobileShell against an in-memory keychain. Picking
// Traditional (Taiwan) in Settings › Chinese output — without tapping Save —
// stores only that field (an edited-but-unsaved key stays unstored and stays
// in the form), and the next recording's pipeline uses the new value.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shinsoku_mobile/app/mobile_shell.dart';
import 'package:shinsoku_mobile/features/record/record_view.dart';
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

  setUp(() {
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

  testWidgets('pick Taiwan without Save: stored alone, next pipeline uses it', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final pipelineSettings = <ProviderSettings>[];
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildSkTheme(Brightness.dark),
        home: MobileShell(
          pipelineFactory: (settings) {
            pipelineSettings.add(settings);
            return ScriptedPipeline();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Settings tab.
    await tester.tap(find.text(en.tabSettings).last);
    await tester.pumpAndSettle();
    // M07: the tier-B scene taps the row without scrolling, so it is on the
    // first Settings screen of a phone (above the tab bar).
    final row = find.byKey(const ValueKey('chinese-output-row'));
    expect(row.hitTestable(), findsOneWidget);
    expect(tester.getRect(row).bottom, lessThan(874 - 100));
    // The scene finds the row and the choice by these identifiers (M17).
    expect(find.bySemanticsIdentifier('settings.chinese-output'), findsOne);

    // Edit the stored key but do not save it.
    final keyField = find.byWidgetPredicate(
      (w) => w is EditableText && w.controller.text == 'example-stored-key',
    );
    await tester.scrollUntilVisible(
      keyField,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(keyField, 'example-unsaved-key');
    await tester.pumpAndSettle();

    // Pick Traditional (Taiwan).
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
    expect(stored('bailianApiKey'), 'example-stored-key');
    expect(
      find.descendant(
        of: row,
        matching: find.text(en.settingsChineseOutputTaiwan),
      ),
      findsOneWidget,
    );
    // The form keeps the unsaved edit.
    expect(
      find.byWidgetPredicate(
        (w) => w is EditableText && w.controller.text == 'example-unsaved-key',
        skipOffstage: false,
      ),
      findsOneWidget,
    );
    expect(find.byType(SnackBar), findsNothing);

    // Record: the pipeline built now uses the stored settings with tw.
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
    expect(pipelineSettings.last.bailianApiKey, 'example-stored-key');
    semantics.dispose();
  });
}
