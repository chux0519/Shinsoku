// settings-autosave T1: every Settings change is stored without a Save button.
// Picks store at once; text fields store SettingsView.storeDelay after typing
// stops, or at once on focus loss, leaving Settings, the app going to the
// background and dispose (invariant S1). What comes back from the store never
// resets the form. Also i18n-01 I3: a store keeps the language hints.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shinsoku_mobile/features/settings/settings_view.dart';
import 'package:shinsoku_mobile/l10n/l10n.dart';
import 'package:shinsoku_mobile/services/provider_settings.dart';
import 'package:shinsoku_mobile/ui/theme.dart';

import '../support/l10n.dart' show en;

const _initialKey = 'example-key-0';

ProviderSettings _initial() => ProviderSettings.defaults().copyWith(
  speechProvider: 'bailian',
  bailianApiKey: _initialKey,
  sonioxLanguageHints: ['ja', 'en'],
  bailianLanguageHint: 'zh',
);

/// Plays the shell: stores through [store] and hands the stored settings back
/// to Settings (as MobileShell does after each successful store).
class _Host extends StatefulWidget {
  const _Host({required this.store, this.visible = true, this.show = true});

  final Future<void> Function(ProviderSettings) store;
  final bool visible;
  final bool show;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  ProviderSettings settings = _initial();

  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: buildSkTheme(Brightness.dark),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: !widget.show
          ? const SizedBox()
          : TickerMode(
              enabled: widget.visible,
              child: SettingsView(
                microphoneAllowed: true,
                keyboardExtensionEnabled: false,
                cloudProcessingEnabled: true,
                providerSettings: settings,
                providerSettingsLoading: false,
                onMicrophonePressed: () {},
                onKeyboardChanged: (_) {},
                onCloudProcessingChanged: (_) {},
                onProviderSettingsChanged: (s) async {
                  await widget.store(s);
                  if (mounted) setState(() => settings = s);
                },
              ),
            ),
    ),
  );
}

void main() {
  late List<ProviderSettings> stored;
  Future<void> store(ProviderSettings s) async => stored.add(s);

  setUp(() => stored = []);

  Future<void> pumpHost(
    WidgetTester tester, {
    Future<void> Function(ProviderSettings)? onStore,
    bool visible = true,
    bool show = true,
  }) async {
    await tester.pumpWidget(
      _Host(store: onStore ?? store, visible: visible, show: show),
    );
    await tester.pumpAndSettle();
  }

  /// The Bailian key field (found by its controller, which survives edits).
  Finder keyField(WidgetTester tester) {
    final initial = find.byWidgetPredicate(
      (w) => w is EditableText && w.controller.text == _initialKey,
      skipOffstage: false,
    );
    final controller = tester.widget<EditableText>(initial).controller;
    return find.byWidgetPredicate(
      (w) => w is EditableText && identical(w.controller, controller),
      skipOffstage: false,
    );
  }

  Future<Finder> showKey(WidgetTester tester) async {
    final field = keyField(tester);
    await tester.scrollUntilVisible(
      field,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    return field;
  }

  Future<Finder> openChineseOutput(WidgetTester tester) async {
    final row = find.byKey(const ValueKey('chinese-output-row'));
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    return row;
  }

  String text(WidgetTester tester, Finder f) =>
      tester.widget<EditableText>(f).controller.text;

  testWidgets('no Save button; opening Settings stores nothing', (
    tester,
  ) async {
    await pumpHost(tester);
    await tester.pump(SettingsView.storeDelay * 2);
    expect(find.textContaining('Save'), findsNothing);
    expect(stored, isEmpty);
  });

  testWidgets('a pick stores at once, with the stored language hints', (
    tester,
  ) async {
    await pumpHost(tester);
    final row = await openChineseOutput(tester);
    await tester.tap(find.byKey(const ValueKey('chinese-output-tw')));
    await tester.pumpAndSettle();
    expect(stored, hasLength(1));
    expect(stored.last.chineseOutput, 'tw');
    expect(stored.last.bailianApiKey, _initialKey);
    // i18n-01 I3: not edited in Settings, never dropped.
    expect(stored.last.sonioxLanguageHints, ['ja', 'en']);
    expect(stored.last.bailianLanguageHint, 'zh');
    expect(
      find.descendant(
        of: row,
        matching: find.text(en.settingsChineseOutputTaiwan),
      ),
      findsOneWidget,
    );
    // No snackbar: the row shows the value.
    expect(find.byType(SnackBar), findsNothing);

    // A toggle too.
    await tester.tap(find.text(en.settingsPostProcessingTitle));
    await tester.pumpAndSettle();
    expect(stored, hasLength(2));
    expect(
      stored.last.textTransformEnabled,
      !ProviderSettings.defaults().textTransformEnabled,
    );
    expect(stored.last.chineseOutput, 'tw');
  });

  testWidgets('typing stores once, after it stops, trimmed', (tester) async {
    await pumpHost(tester);
    final field = await showKey(tester);
    await tester.enterText(field, ' example-key-1');
    await tester.pump(SettingsView.storeDelay ~/ 2);
    await tester.enterText(field, ' example-key-12 ');
    await tester.pump(SettingsView.storeDelay ~/ 2);
    expect(stored, isEmpty, reason: 'still typing');
    await tester.pump(SettingsView.storeDelay);
    expect(stored, hasLength(1));
    expect(stored.single.bailianApiKey, 'example-key-12');
    // The form keeps exactly what was typed (the store trims, the field not).
    expect(text(tester, field), ' example-key-12 ');
  });

  testWidgets('the stored value coming back keeps the caret and the typing', (
    tester,
  ) async {
    await pumpHost(tester);
    final field = await showKey(tester);
    await tester.showKeyboard(field);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'example-key-a',
        selection: TextSelection.collapsed(offset: 5),
      ),
    );
    await tester.pump(SettingsView.storeDelay);
    await tester.pumpAndSettle();
    expect(stored.single.bailianApiKey, 'example-key-a');
    final controller = tester.widget<EditableText>(field).controller;
    expect(controller.text, 'example-key-a');
    expect(controller.selection, const TextSelection.collapsed(offset: 5));
    expect(tester.binding.focusManager.primaryFocus?.hasFocus, isTrue);
  });

  testWidgets('focus loss stores before the delay', (tester) async {
    await pumpHost(tester);
    final field = await showKey(tester);
    await tester.enterText(field, 'example-key-focus');
    await tester.pump();
    expect(stored, isEmpty);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    expect(stored.single.bailianApiKey, 'example-key-focus');
    await tester.pump(SettingsView.storeDelay * 2);
    expect(stored, hasLength(1), reason: 'no second store');
  });

  testWidgets('leaving Settings (tab hidden) stores before the delay', (
    tester,
  ) async {
    await pumpHost(tester);
    final field = await showKey(tester);
    await tester.enterText(field, 'example-key-tab');
    await tester.pump();
    await tester.pumpWidget(_Host(store: store, visible: false));
    await tester.pump();
    expect(stored.single.bailianApiKey, 'example-key-tab');
  });

  testWidgets('the app going to the background stores before the delay', (
    tester,
  ) async {
    await pumpHost(tester);
    final field = await showKey(tester);
    await tester.enterText(field, 'example-key-bg');
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(stored.single.bailianApiKey, 'example-key-bg');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  testWidgets('dispose stores a pending edit', (tester) async {
    await pumpHost(tester);
    final field = await showKey(tester);
    await tester.enterText(field, 'example-key-gone');
    await tester.pump();
    await tester.pumpWidget(_Host(store: store, show: false));
    await tester.pump();
    expect(stored.single.bailianApiKey, 'example-key-gone');
  });

  testWidgets('a failed store keeps the typed text and says so', (
    tester,
  ) async {
    var fail = true;
    await pumpHost(
      tester,
      onStore: (s) async {
        if (fail) throw Exception('keychain');
        stored.add(s);
      },
    );
    final field = await showKey(tester);
    await tester.enterText(field, 'example-key-kept');
    await tester.pump(SettingsView.storeDelay);
    await tester.pump();
    expect(text(tester, field), 'example-key-kept');
    expect(
      find.textContaining(en.settingsSaveFailed('').trim()),
      findsOneWidget,
    );
    // The next flush retries the same value.
    fail = false;
    FocusManager.instance.primaryFocus?.unfocus();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(stored.single.bailianApiKey, 'example-key-kept');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });
}
