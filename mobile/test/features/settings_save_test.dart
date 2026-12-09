// i18n-01 I3: saving Settings keeps the language hints (they are not edited
// there; R1 — what first launch or the user stored is never dropped).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shinsoku_mobile/features/settings/settings_view.dart';
import 'package:shinsoku_mobile/l10n/l10n.dart';
import 'package:shinsoku_mobile/services/provider_settings.dart';
import 'package:shinsoku_mobile/ui/theme.dart';

import '../support/l10n.dart' show en;

Widget _settings(
  ProviderSettings settings,
  ValueChanged<ProviderSettings> onSaved, {
  Future<void> Function(String value)? onChineseOutput,
}) => MaterialApp(
  theme: buildSkTheme(Brightness.dark),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: SettingsView(
      microphoneAllowed: true,
      keyboardExtensionEnabled: false,
      cloudProcessingEnabled: true,
      providerSettings: settings,
      providerSettingsLoading: false,
      providerSettingsSaving: false,
      onMicrophonePressed: () {},
      onKeyboardChanged: (_) {},
      onCloudProcessingChanged: (_) {},
      onProviderSettingsSaved: (s) async => onSaved(s),
      onChineseOutputChanged: onChineseOutput ?? (_) async {},
    ),
  ),
);

Future<void> _tapSave(WidgetTester tester) async {
  final save = find.text(en.settingsSave);
  await tester.scrollUntilVisible(
    save,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(save);
  await tester.pumpAndSettle();
  await tester.tap(save);
  await tester.pumpAndSettle();
}

void main() {
  Future<Finder> openChineseOutput(WidgetTester tester) async {
    final row = find.byKey(const ValueKey('chinese-output-row'));
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    return row;
  }

  Finder rowShows(Finder row, String text) =>
      find.descendant(of: row, matching: find.text(text));

  // zh-hant-02: the row applies on pick (no Save); Save then carries the same value.
  testWidgets('Chinese output: pick Taiwan stores tw without Save', (
    tester,
  ) async {
    ProviderSettings? saved;
    final picked = <String>[];
    await tester.pumpWidget(
      _settings(
        ProviderSettings.defaults(),
        (s) => saved = s,
        onChineseOutput: (v) async => picked.add(v),
      ),
    );
    final row = await openChineseOutput(tester);
    expect(find.text(en.settingsChineseOutputNote), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('chinese-output-tw')));
    await tester.pumpAndSettle();
    expect(picked, ['tw']);
    expect(saved, isNull);
    expect(rowShows(row, en.settingsChineseOutputTaiwan), findsOneWidget);
    // No success snackbar: the row shows the value.
    expect(find.byType(SnackBar), findsNothing);
    await _tapSave(tester);
    expect(saved?.chineseOutput, 'tw');
  });

  testWidgets('Chinese output: a failed store reverts the row', (tester) async {
    await tester.pumpWidget(
      _settings(
        ProviderSettings.defaults().copyWith(chineseOutput: 'hk'),
        (_) {},
        onChineseOutput: (_) async => throw Exception('keychain'),
      ),
    );
    final row = await openChineseOutput(tester);
    await tester.tap(find.byKey(const ValueKey('chinese-output-tw')));
    await tester.pumpAndSettle();
    expect(rowShows(row, en.settingsChineseOutputHongKong), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(
      find.textContaining(en.settingsSaveFailed('').trim()),
      findsOneWidget,
    );
  });

  testWidgets('Chinese output: untouched Save keeps As recognized', (
    tester,
  ) async {
    ProviderSettings? saved;
    await tester.pumpWidget(
      _settings(ProviderSettings.defaults(), (s) => saved = s),
    );
    await _tapSave(tester);
    expect(saved?.chineseOutput, '');
  });

  testWidgets('Save keeps the stored language hints', (tester) async {
    ProviderSettings? saved;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildSkTheme(Brightness.dark),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SettingsView(
            microphoneAllowed: true,
            keyboardExtensionEnabled: false,
            cloudProcessingEnabled: true,
            providerSettings: ProviderSettings.defaults().copyWith(
              speechProvider: 'soniox',
              sonioxLanguageHints: ['ja', 'en'],
              bailianLanguageHint: 'zh',
            ),
            providerSettingsLoading: false,
            providerSettingsSaving: false,
            onMicrophonePressed: () {},
            onKeyboardChanged: (_) {},
            onCloudProcessingChanged: (_) {},
            onProviderSettingsSaved: (settings) async => saved = settings,
            onChineseOutputChanged: (_) async {},
          ),
        ),
      ),
    );
    final save = find.text(en.settingsSave);
    await tester.scrollUntilVisible(
      save,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    // Fully on screen: the row may stop at the viewport edge.
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(saved, isNotNull);
    expect(saved!.speechProvider, 'soniox');
    expect(saved!.sonioxLanguageHints, ['ja', 'en']);
    expect(saved!.bailianLanguageHint, 'zh');
  });
}
