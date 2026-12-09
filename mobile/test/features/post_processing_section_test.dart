// polish-01 P2: Settings › Post-processing — presets, same-key, Browse, Test,
// warnings, and what Save stores.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shinsoku_mobile/features/settings/post_processing_section.dart';
import 'package:shinsoku_mobile/features/settings/settings_view.dart';
import 'package:shinsoku_mobile/l10n/l10n.dart';
import 'package:shinsoku_mobile/services/polish_models.dart';
import 'package:shinsoku_mobile/services/polish_provider.dart';
import 'package:shinsoku_mobile/services/provider_settings.dart';
import 'package:shinsoku_mobile/ui/theme.dart';

import '../support/l10n.dart' show en;

class _MemoryCache extends PolishModelCache {
  _MemoryCache();
  PolishModelList? list;
  @override
  Future<PolishModelList?> read(String preset, String base) async => list;
  @override
  Future<void> write(String preset, String base, PolishModelList list) async =>
      this.list = list;
}

Widget _app(Widget child) => MaterialApp(
  theme: buildSkTheme(Brightness.light),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: ListView(children: [child])),
);

Future<void> _tapVisible(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  test('form: preset sets base/model and drops an own key', () {
    final form = PolishForm()
      ..apply(
        ProviderSettings.defaults().copyWith(
          polishPreset: 'openai',
          polishApiBase: 'https://example-openai.invalid/v1',
          polishApiKey: 'example-own',
          polishModel: 'gpt-4o-mini',
        ),
      );
    expect(form.sameKey, isFalse);
    form.choosePreset('deepseek');
    expect(form.base.text, polishPresetFor('deepseek').base);
    expect(form.model.text, polishPresetFor('deepseek').defaultModel);
    expect(form.key.text, isEmpty);
    form.base.text = 'https://example-llm.invalid/v1';
    form.choosePreset(polishPresetCustom);
    expect(form.base.text, 'https://example-llm.invalid/v1', reason: 'kept');
    final saved = form.applyTo(ProviderSettings.defaults());
    expect(saved.polishPreset, polishPresetCustom);
    expect(
      saved.effectivePolishModel,
      polishPresetFor('deepseek').defaultModel,
    );
    form.dispose();
  });

  test('form: Bailian same-key saves an empty own key', () {
    final form = PolishForm()
      ..apply(ProviderSettings.defaults().copyWith(bailianApiKey: 'example-k'));
    expect(form.sameKey, isTrue);
    form.key.text = 'ignored';
    expect(form.applyTo(ProviderSettings.defaults()).polishApiKey, isEmpty);
    expect(form.target('example-k').apiKey, 'example-k');
    form.sameKey = false;
    expect(form.applyTo(ProviderSettings.defaults()).polishApiKey, 'ignored');
    form.dispose();
  });

  testWidgets('Browse picks a model; manual entry; missing-model warning', (
    tester,
  ) async {
    final form = PolishForm()
      ..apply(
        ProviderSettings.defaults().copyWith(
          bailianApiKey: 'example-key',
          polishModel: 'example-old',
        ),
      );
    final cache = _MemoryCache();
    await tester.pumpWidget(
      _app(
        PostProcessingSection(
          form: form,
          recognitionKey: () => 'example-key',
          cache: cache,
          flaggedModel: '',
          loadModels: (t) async => const [
            PolishModelInfo('example-chat'),
            PolishModelInfo('example-asr-realtime'),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(en.settingsPolishModelMissing('example-old')),
      findsNothing,
    );

    await _tapVisible(tester, find.byKey(const ValueKey('polish-browse')));
    expect(find.byKey(const ValueKey('polish-model-example-chat')), findsOne);
    expect(
      find.byKey(const ValueKey('polish-model-example-asr-realtime')),
      findsNothing,
      reason: 'deny list',
    );
    await tester.tap(find.byKey(const ValueKey('polish-models-show-all')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('polish-model-example-asr-realtime')),
      findsOne,
    );
    await tester.tap(find.byKey(const ValueKey('polish-model-example-chat')));
    await tester.pumpAndSettle();
    expect(form.model.text, 'example-chat');
    expect(cache.list!.models, hasLength(2), reason: 'list cached');

    form.model.text = 'example-old';
    await tester.pumpAndSettle();
    expect(find.text(en.settingsPolishModelMissing('example-old')), findsOne);

    await _tapVisible(tester, find.byKey(const ValueKey('polish-browse')));
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('polish-models-search')),
        matching: find.byType(EditableText),
      ),
      'example-typed',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('polish-models-use-typed')));
    await tester.pumpAndSettle();
    expect(form.model.text, 'example-typed');
  });

  testWidgets('Browse error: no list → type the id', (tester) async {
    final form = PolishForm()..apply(ProviderSettings.defaults());
    await tester.pumpWidget(
      _app(
        PostProcessingSection(
          form: form,
          recognitionKey: () => 'example-key',
          cache: _MemoryCache(),
          flaggedModel: '',
          loadModels: (t) async => throw const PolishModelsFailure(
            PolishModelsFailureKind.noList,
            'example',
          ),
        ),
      ),
    );
    await _tapVisible(tester, find.byKey(const ValueKey('polish-browse')));
    expect(find.text(en.polishModelsErrNoList), findsOne);
  });

  testWidgets('Test: success and model-unavailable', (tester) async {
    final form = PolishForm()
      ..apply(
        ProviderSettings.defaults().copyWith(bailianApiKey: 'example-key'),
      );
    var status = 200;
    http.Request? sent;
    await tester.pumpWidget(
      _app(
        PostProcessingSection(
          form: form,
          recognitionKey: () => 'example-key',
          cache: _MemoryCache(),
          flaggedModel: '',
          httpClient: () => MockClient((r) async {
            sent = r;
            return http.Response(
              jsonEncode(
                status == 200
                    ? {
                        'choices': [
                          {
                            'message': {'content': 'OK'},
                          },
                        ],
                      }
                    : {
                        'error': {'code': 'model_not_found', 'message': 'gone'},
                      },
              ),
              status,
            );
          }),
        ),
      ),
    );
    await _tapVisible(tester, find.byKey(const ValueKey('polish-test')));
    expect(find.text(en.settingsPolishTestOk('qwen-flash')), findsOne);
    expect(sent!.headers['Authorization'], 'Bearer example-key');
    expect(jsonDecode(sent!.body)['model'], 'qwen-flash');
    status = 404;
    await _tapVisible(tester, find.byKey(const ValueKey('polish-test')));
    expect(find.text(en.settingsPolishTestFailed), findsOne);
    expect(find.text(en.failureModelUnavailable('qwen-flash')), findsOne);
  });

  testWidgets('base warnings and the custom host note', (tester) async {
    final form = PolishForm()
      ..apply(
        ProviderSettings.defaults().copyWith(
          polishPreset: polishPresetCustom,
          polishApiBase: 'http://example-llm.invalid',
          polishModel: 'm',
        ),
      );
    await tester.pumpWidget(
      _app(
        PostProcessingSection(
          form: form,
          recognitionKey: () => '',
          cache: _MemoryCache(),
          flaggedModel: 'm',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(en.settingsPolishBaseInsecure), findsOne);
    expect(find.text(en.settingsPolishBaseNoVersion), findsOne);
    expect(
      find.text(en.settingsPolishCustomHost('example-llm.invalid')),
      findsOne,
    );
    expect(find.text(en.settingsPolishModelFlagged('m')), findsOne);
    expect(find.byKey(const ValueKey('polish-same-key')), findsNothing);
  });

  testWidgets('Settings Save stores the post-processing card', (tester) async {
    ProviderSettings? saved;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildSkTheme(Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SettingsView(
            microphoneAllowed: true,
            keyboardExtensionEnabled: false,
            cloudProcessingEnabled: true,
            providerSettings: ProviderSettings.defaults().copyWith(
              bailianApiKey: 'example-key',
              bailianTextModel: 'qwen3.5-flash',
            ),
            providerSettingsLoading: false,
            providerSettingsSaving: false,
            onMicrophonePressed: () {},
            onKeyboardChanged: (_) {},
            onCloudProcessingChanged: (_) {},
            onProviderSettingsSaved: (s) async => saved = s,
            onChineseOutputChanged: (_) async {},
            polishModelCache: _MemoryCache(),
            polishFlaggedModel: '',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final model = find.descendant(
      of: find.byKey(const ValueKey('polish-model')),
      matching: find.byType(EditableText),
    );
    await tester.scrollUntilVisible(
      model,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(model);
    await tester.pumpAndSettle();
    expect(
      tester.widget<EditableText>(model).controller.text,
      'qwen3.5-flash',
      reason: 'migrated, no re-entry',
    );
    await tester.enterText(model, 'qwen-plus');
    final save = find.text(en.settingsSave);
    await tester.scrollUntilVisible(
      save,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await _tapVisible(tester, save);
    expect(saved!.polishModel, 'qwen-plus');
    expect(saved!.polishPreset, polishPresetBailianCn);
    expect(saved!.polishApiKey, isEmpty);
    expect(saved!.effectivePolishKey, 'example-key');
    expect(saved!.bailianTextModel, 'qwen3.5-flash', reason: 'legacy kept');
  });

  testWidgets('the settings/post-processing link scrolls to the card', (
    tester,
  ) async {
    final reveal = ValueNotifier<int>(0);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildSkTheme(Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SettingsView(
            microphoneAllowed: true,
            keyboardExtensionEnabled: false,
            cloudProcessingEnabled: true,
            providerSettings: ProviderSettings.defaults(),
            providerSettingsLoading: false,
            providerSettingsSaving: false,
            onMicrophonePressed: () {},
            onKeyboardChanged: (_) {},
            onCloudProcessingChanged: (_) {},
            onProviderSettingsSaved: (_) async {},
            onChineseOutputChanged: (_) async {},
            polishModelCache: _MemoryCache(),
            polishFlaggedModel: '',
            revealPostProcessing: reveal,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final browse = find.byKey(const ValueKey('polish-browse'));
    bool onScreen() =>
        browse.evaluate().isNotEmpty &&
        tester.getRect(browse).bottom <=
            tester.view.physicalSize.height / tester.view.devicePixelRatio;
    expect(onScreen(), isFalse);
    reveal.value++;
    await tester.pumpAndSettle();
    expect(onScreen(), isTrue);
    expect(
      tester.getRect(find.byKey(const ValueKey('polish-provider'))).top,
      lessThan(160),
    );
  });
}
