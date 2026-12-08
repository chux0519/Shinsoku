// kb-inline-01 K5a: Settings › Keyboard › "Record inside the keyboard" (the
// kill switch the keyboard reads from the App Group, KB1). Default on; a tap
// writes through; a stored "off" loads.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shinsoku_mobile/features/settings/record_in_keyboard_row.dart';
import 'package:shinsoku_mobile/features/settings/settings_view.dart';
import 'package:shinsoku_mobile/l10n/l10n.dart';
import 'package:shinsoku_mobile/services/keyboard_record_setting.dart';
import 'package:shinsoku_mobile/ui/ui.dart';

import '../support/l10n.dart' show en;

class _FakeBridge implements KeyboardRecordSettingBridge {
  _FakeBridge(this.stored);
  bool? stored;
  final writes = <bool>[];

  @override
  Future<bool?> read() async => stored;

  @override
  Future<void> write(bool value) async {
    writes.add(value);
    stored = value;
  }
}

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    theme: buildSkTheme(Brightness.dark),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: ListView(children: [child])),
  ),
);

bool _switchValue(WidgetTester tester) =>
    tester.widget<SkSwitch>(find.byType(SkSwitch)).value;

void main() {
  testWidgets('never written → on; a tap stores off, another stores on', (
    tester,
  ) async {
    final bridge = _FakeBridge(null);
    await _pump(
      tester,
      RecordInKeyboardRow(setting: KeyboardRecordSetting(bridge: bridge)),
    );
    await tester.pumpAndSettle();
    expect(find.text(en.settingsRecordInKeyboard), findsOneWidget);
    expect(find.text(en.settingsRecordInKeyboardSubtitle), findsOneWidget);
    expect(_switchValue(tester), isTrue);

    await tester.tap(find.text(en.settingsRecordInKeyboard));
    await tester.pumpAndSettle();
    expect(bridge.writes, [false]);
    expect(_switchValue(tester), isFalse);

    await tester.tap(find.byType(SkSwitch));
    await tester.pumpAndSettle();
    expect(bridge.writes, [false, true]);
    expect(_switchValue(tester), isTrue);
  });

  testWidgets('a stored off loads as off', (tester) async {
    await _pump(
      tester,
      RecordInKeyboardRow(
        setting: KeyboardRecordSetting(bridge: _FakeBridge(false)),
      ),
    );
    await tester.pumpAndSettle();
    expect(_switchValue(tester), isFalse);
  });

  test('no native channel → default on, save reports not stored', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final setting = KeyboardRecordSetting();
    expect(await setting.load(), isTrue);
    expect(await setting.save(false), isFalse);
  });

  test('the channel speaks the native method names', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(MethodChannelKeyboardRecordSetting.channel, (
          call,
        ) async {
          calls.add(call);
          return call.method == 'recordInKeyboard' ? false : null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            MethodChannelKeyboardRecordSetting.channel,
            null,
          ),
    );
    final setting = KeyboardRecordSetting();
    expect(await setting.load(), isFalse);
    expect(await setting.save(true), isTrue);
    expect(calls.map((c) => c.method), [
      'recordInKeyboard',
      'setRecordInKeyboard',
    ]);
    expect(calls.last.arguments, {'value': true});
  });

  testWidgets('Settings shows the row in the Keyboard section', (tester) async {
    await _pump(
      tester,
      const SettingsKeyboardSection(recordInKeyboardPreview: true),
    );
    expect(find.text(en.settingsSectionKeyboard.toUpperCase()), findsOneWidget);
    expect(find.text(en.settingsRecordInKeyboard), findsOneWidget);
  });
}
