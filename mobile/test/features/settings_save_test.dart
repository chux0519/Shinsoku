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
  ValueChanged<ProviderSettings> onSaved,
) => MaterialApp(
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
  // zh-hant-01: Chinese output row → sheet → Save stores the choice; untouched it stays As recognized.
  testWidgets('Chinese output: pick Taiwan, Save stores tw', (tester) async {
    ProviderSettings? saved;
    await tester.pumpWidget(
      _settings(ProviderSettings.defaults(), (s) => saved = s),
    );
    final row = find.byKey(const ValueKey('chinese-output-row'));
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: row,
        matching: find.text(en.settingsChineseOutputAsRecognized),
      ),
      findsOneWidget,
    );
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.text(en.settingsChineseOutputNote), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('chinese-output-tw')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: row,
        matching: find.text(en.settingsChineseOutputTaiwan),
      ),
      findsOneWidget,
    );
    await _tapSave(tester);
    expect(saved?.chineseOutput, 'tw');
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
