// Scenes for the tier-A host review (see host_review_test.dart). Each scene
// builds a real screen with fake data: no network, no plugins.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shinsoku_mobile/app/shell_scaffold.dart';
import 'package:shinsoku_mobile/features/drafts/draft_editor_page.dart';
import 'package:shinsoku_mobile/features/drafts/drafts_view.dart';
import 'package:shinsoku_mobile/services/live_transcript.dart';
import 'package:shinsoku_mobile/features/record/record_view.dart';
import 'package:shinsoku_mobile/features/record/recovered_card.dart';
import 'package:shinsoku_mobile/services/recovered_dictations.dart';
import 'package:shinsoku_mobile/features/settings/field_rules_view.dart';
import 'package:shinsoku_mobile/features/settings/keyboard_setup_view.dart';
import 'package:shinsoku_mobile/features/settings/on_device_row.dart';
import 'package:shinsoku_mobile/features/settings/post_processing_section.dart';
import 'package:shinsoku_mobile/features/settings/use_in_apps_view.dart';
import 'package:shinsoku_mobile/services/field_rules.dart';
import 'package:shinsoku_mobile/features/settings/chinese_output_row.dart';
import 'package:shinsoku_mobile/features/settings/profile_chooser_sheet.dart';
import 'package:shinsoku_mobile/features/settings/profile_editor_sheet.dart';
import 'package:shinsoku_mobile/features/settings/provider_configs_page.dart';
import 'package:shinsoku_mobile/features/settings/provider_import_sheet.dart';
import 'package:shinsoku_mobile/features/settings/settings_view.dart';
import 'package:shinsoku_mobile/services/provider_configs.dart';
import 'package:shinsoku_mobile/services/provider_link.dart';
import 'package:shinsoku_mobile/nearby/nearby_microphone_view.dart';
import 'package:shinsoku_mobile/nearby/nearby_models.dart';
import 'package:shinsoku_mobile/nearby/nearby_tab.dart';
import 'package:shinsoku_mobile/services/capture_types.dart';
import 'package:shinsoku_mobile/services/drafts.dart';
import 'package:shinsoku_mobile/services/on_device_speech.dart';
import 'package:shinsoku_mobile/services/polish_models.dart';
import 'package:shinsoku_mobile/services/polish_provider.dart';
import 'package:shinsoku_mobile/services/provider_settings.dart';
import 'package:shinsoku_mobile/services/smoke_test.dart';
import 'package:shinsoku_mobile/services/voice_profiles.dart';
import 'package:shinsoku_mobile/ui/ui.dart';
import 'package:shinsoku_mobile/l10n/l10n.dart';
import 'package:shinsoku_mobile/services/active_profile.dart';
import 'package:shinsoku_mobile/services/profile_reason.dart';
import 'package:shinsoku_mobile/services/pro_entitlement.dart';

typedef SceneBuilder = Widget Function();

/// Shinsoku Pro for a scene (pricing-01): scenes of Pro features render
/// owned unless they are the locked variant.
Widget _pro(Widget child, {bool owned = true, FakeProEntitlement? pro}) =>
    ProScope(
      entitlement: pro ?? FakeProEntitlement(owned: owned),
      child: child,
    );

const sampleTranscript =
    'Let us move the design review to Thursday afternoon, and send the '
    'updated keyboard screenshots to the team before then.';

final _now = DateTime.now();

List<DraftEntry> sampleDrafts() => [
  DraftEntry(
    text: sampleTranscript,
    profileName: 'Bailian',
    createdAt: _now.subtract(const Duration(minutes: 3)),
    configName: 'Shinsoku test service',
    recognitionProvider: 'soniox',
  ),
  DraftEntry(
    text: 'Pick up the parcel at the front desk after six.',
    profileName: 'Soniox',
    createdAt: _now.subtract(const Duration(hours: 2)),
    configName: 'My configuration',
    recognitionProvider: 'bailian',
  ),
  DraftEntry(
    text:
        'Notes for the call: pricing page copy, the iPhone Duo layout, and '
        'whether the keyboard should remember the last profile.',
    profileName: 'Bailian',
    createdAt: _now.subtract(const Duration(days: 1, hours: 1)),
  ),
  DraftEntry(
    text: 'Remind me to renew the example-host certificate on Monday.',
    profileName: 'Bailian',
    createdAt: _now.subtract(const Duration(days: 4)),
  ),
];

/// The real shell with all four pages, [index] selected (and shown in the
/// second pane on regular widths). [record] / [drafts] replace the defaults.
Widget _tab(
  int index, {
  Widget? record,
  Widget? drafts,
  Widget? nearby,
  Widget? settings,
}) => ShellScaffold(
  tabIndex: index,
  secondaryIndex: index == 0 ? 1 : index,
  onTabSelected: (_) {},
  pages: [
    record ?? _recordView(),
    drafts ?? _draftsView(sampleDrafts()),
    nearby ?? const NearbyTab(profiles: _nearbyProfiles),
    settings ?? _settingsView(),
  ],
);

/// A status built from the scene's localized strings (so pseudo renders show
/// pseudo text, not English).
typedef _StatusOf = SmokeTestStatus Function(AppLocalizations l);

Widget _recordView({
  CaptureState state = CaptureState.idle,
  bool microphoneAllowed = true,
  _StatusOf? status,
  LiveTranscript? live,
  RecoveredDictations? recovered,
}) => Builder(
  builder: (context) => RecordView(
    transcript: live == null ? null : ValueNotifier(live),
    onSaveText: (_) {},
    onCopyText: (_) {},
    profiles: defaultVoiceProfiles,
    selectedProfileIndex: 0,
    captureState: state,
    microphoneAllowed: microphoneAllowed,
    smokeTestStatus: status?.call(context.l10n),
    onProfileSelected: (_) {},
    onCapturePressed: () {},
    onOpenMicrophoneSettings: () {},
    onOpenSettings: () {},
    profileReason: activeProfileReason(
      context.l10n,
      'Dictation',
      ProfileSource.byDefault,
    ),
    recovered: recovered == null ? null : RecoveredCard(recovered: recovered),
  ),
);

Widget _record({
  CaptureState state = CaptureState.idle,
  bool microphoneAllowed = true,
  _StatusOf? status,
  LiveTranscript? live,
  RecoveredDictations? recovered,
}) => _tab(
  0,
  record: _recordView(
    state: state,
    microphoneAllowed: microphoneAllowed,
    status: status,
    live: live,
    recovered: recovered,
  ),
);

/// kb-inline-01 K4: the keyboard left undelivered dictations (no disk, no
/// network: the card's state is set directly).
class _NoJournals implements RecoveryJournalSource {
  const _NoJournals();
  @override
  Future<List<RecoveredDictation>> list() async => const [];
  @override
  Future<void> remove(String id) async {}
  @override
  Future<Uint8List> audio(RecoveredDictation d) async => Uint8List(0);
}

RecoveredDictations _recovered(
  RecoveredPhase phase, {
  int count = 1,
  String? text,
  Object? error,
  RecoveredPartial? partial,
}) {
  final now = DateTime.now();
  return RecoveredDictations(
    source: const _NoJournals(),
    transcribe: (_, _) async => '',
    makeLatest: (_, _) async {},
    copy: (_) async {},
  )..debugShow(
    [
      for (var i = 0; i < count; i++)
        RecoveredDictation(
          id: 'example-$i',
          startedAt: DateTime(now.year, now.month, now.day, 10, 42 - i),
          seconds: 35.0 + 60 * i,
          provider: 'soniox',
          profileId: 'dictation',
          paths: const ['/example/a-0.wav'],
          partial: partial,
        ),
    ],
    phase: phase,
    text: text,
    error: error,
  );
}

/// Live words as a streaming provider sends them: committed sentences, then
/// the interim words still being recognised.
const _liveCommitted =
    'Let us move the design review to Thursday afternoon, and send the ';
const _livePending = 'updated keyboard screen';

SmokeTestStatus _doneStatus(AppLocalizations l) => SmokeTestStatus(
  label: l.recordTranscribed,
  detail: 'provider=bailian appStopToDraft=640ms',
  transcript: sampleTranscript,
  finished: true,
);

Widget _draftsView(List<DraftEntry> drafts) => DraftsView(
  drafts: drafts,
  onDelete: (_) {},
  onEdit: (_) {},
  onCopy: (_) {},
);

Widget _settingsView({
  ValueListenable<int>? reveal,
  ProviderSettings? settings,
  double scrollOffset = 0,
}) => SettingsView(
  initialScrollOffset: scrollOffset,
  microphoneAllowed: true,
  keyboardExtensionEnabled: false,
  cloudProcessingEnabled: true,
  providerSettings:
      settings ??
      ProviderSettings.defaults().copyWith(bailianApiKey: 'example-key-0000'),
  providerSettingsLoading: false,
  onMicrophonePressed: () {},
  onKeyboardChanged: (_) {},
  onCloudProcessingChanged: (_) {},
  onProviderSettingsChanged: (_) async {},
  profiles: defaultVoiceProfiles,
  onProfileAdded: () {},
  onProfileOpened: (_) {},
  onDevicePreview: OnDeviceState.installed,
  revealPostProcessing: reveal,
  onPasteSetupLink: () async {},
  providerConfigs: _sampleConfigs(active: 'mine'),
  onSwitchProviderConfig: (_) async {},
);

class _PreviewLive implements LiveProviderSettings {
  @override
  ProviderSettings stored = ProviderSettings.defaults();

  @override
  Future<void> save(ProviderSettings settings) async {}
}

/// provider-configs-01: the migrated entry (no name: "My configuration" in
/// the scene's language) and two from setup links, the first in use.
ProviderConfigs _sampleConfigs({String active = 'relay'}) {
  final values = configValuesOf(ProviderSettings.defaults());
  return ProviderConfigs(live: _PreviewLive())..preview(
    ProviderConfigList(
      activeId: active,
      entries: [
        ProviderConfig(id: 'mine', name: '', values: values),
        ProviderConfig(
          id: 'relay',
          name: 'Shinsoku test service',
          fromLink: true,
          linkLabel: 'Shinsoku test service',
          linkHost: 'example-relay.net',
          values: {...values, 'speechProvider': 'soniox'},
        ),
        ProviderConfig(
          id: 'team',
          name: 'Team Bailian',
          fromLink: true,
          linkHost: 'example-team.net',
          values: values,
        ),
      ],
    ),
  );
}

Widget _settings() => _tab(3);

const _dictation = VoiceProfile(
  id: 'dictation',
  name: 'Dictation',
  intent: 'Clean speech into natural prose',
  commitSuffix: CommitSuffix.space,
  autoCommit: true,
);

/// A sheet as the modal route shows it: page behind, scrim, sheet at the
/// bottom inside the top safe area.
Widget _sheetOver(Widget page, Widget sheet) => Builder(
  builder: (context) {
    final c = SkColors.of(context);
    return Stack(
      children: [
        page,
        const ModalBarrier(color: Colors.black54),
        Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
            child: Material(
              color: c.raised,
              elevation: 8,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(SkShape.sheet),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: sheet,
            ),
          ),
        ),
      ],
    );
  },
);

const _importLinkFull = ProviderLink(
  label: 'Example relay',
  asr: ProviderLinkAsr(
    provider: 'soniox',
    url: 'wss://example-relay.net/soniox-rt/transcribe-websocket',
    key: 'example-key-0001',
    model: 'stt-rt-v6',
  ),
  polish: ProviderLinkPolish(
    base: 'https://example-relay.net/dashscope/compatible-mode/v1',
    key: 'example-key-0001',
    model: 'qwen-flash',
  ),
);

final scenes = <String, SceneBuilder>{
  'record-idle': () => _record(),
  // Batch provider: no live words, the area says Listening….
  'record-listening': () => _record(state: CaptureState.listening),
  'record-listening-live': () => _record(
    state: CaptureState.listening,
    live: const LiveTranscript(
      committed: _liveCommitted,
      pending: _livePending,
      phase: LivePhase.listening,
    ),
  ),
  'record-result': () => _record(status: _doneStatus),
  // Batch provider waiting for the text.
  'record-processing': () => _record(
    state: CaptureState.processing,
    status: (l) => SmokeTestStatus(
      label: l.recordStatusTranscribing,
      detail: l.recordTranscribingDetail,
    ),
  ),
  // Post-processing profile: the raw words dimmed until the result swaps in.
  'record-processing-live': () => _record(
    state: CaptureState.processing,
    live: const LiveTranscript(
      committed: '$_liveCommitted$_livePending.',
      phase: LivePhase.processing,
    ),
  ),
  // Editing the result with the software keyboard up (see sceneSetups).
  'record-editing': () => _withKeyboard(_record(status: _doneStatus)),
  // The connection dropped: what was heard stays, editable, with a retry.
  'record-dropped': () => _record(
    status: (l) => SmokeTestStatus(
      label: l.recordStopped,
      detail: '${l.recordHeardTextKept} ${l.failureConnectionLost}',
      failed: true,
      finished: true,
      fix: StatusFix.retry,
    ),
    live: const LiveTranscript(
      committed: '$_liveCommitted$_livePending',
      phase: LivePhase.failed,
    ),
  ),
  // Done after an edit: saved into the same draft and republished.
  'record-saved': () => _record(
    status: (l) =>
        SmokeTestStatus(label: l.recordSavedInsert, detail: '', finished: true),
    live: const LiveTranscript(
      committed: sampleTranscript,
      phase: LivePhase.done,
    ),
  ),
  'record-error': () => _record(
    microphoneAllowed: false,
    status: (l) => SmokeTestStatus(
      label: l.recordMicOffLabel,
      detail: l.recordMicOffDetail,
      failed: true,
      finished: true,
      fix: StatusFix.microphone,
    ),
  ),
  'drafts-empty': () => _tab(1, drafts: _draftsView(const [])),
  'drafts-list': () => _tab(1),
  'draft-editor': () => DraftEditorPage(
    draft: sampleDrafts().first,
    onSave: (_) {},
    onCopy: (_) {},
  ),
  'settings': () => _pro(_settings()),
  'keyboard-setup': () => KeyboardSetupView(onOpenSettings: () async => true),
  'use-in-apps': () => _pro(UseInAppsView(onOpenShortcuts: () async => true)),
  'field-rules': () => _pro(_fieldRules()),
  'profile-editor': () => _pro(
    _sheetOver(
      _settings(),
      const ProfileEditorSheet(profile: _dictation, canDelete: true),
    ),
  ),
  'nearby': () => _pro(_tab(2)),
  'nearby-pair': () => _pro(
    _tab(
      2,
      nearby: const NearbyMicrophoneView(
        profiles: _nearbyProfiles,
        initialDesktops: [
          NearbyDesktop(
            serviceName: 'example-desktop',
            host: '192.0.2.10',
            port: 39273,
            certificateSha256:
                '3f9a1c2b7d4e8f60a1b2c3d4e5f60718293a4b5c6d7e8f9012a3b4c5d6e7f809',
            instanceId: 'example-instance',
          ),
          NearbyDesktop(
            serviceName: 'example-laptop',
            host: '192.0.2.11',
            port: 39273,
            certificateSha256:
                'aa11bb22cc33dd44ee55ff6600778899aabbccddeeff00112233445566778899',
            instanceId: 'example-instance-2',
          ),
        ],
      ),
    ),
  ),
  // pricing-01: Shinsoku Pro.
  'pro-sheet': () => _pro(
    _sheetOver(_settings(), const SkProSheet()),
    pro: FakeProEntitlement(),
  ),
  'pro-sheet-loading': () => _pro(
    _sheetOver(_settings(), const SkProSheet()),
    pro: FakeProEntitlement(price: null, busy: true),
  ),
  'pro-sheet-pending': () => _pro(
    _sheetOver(_settings(), const SkProSheet()),
    pro: FakeProEntitlement(notice: ProNotice.pending),
  ),
  'pro-sheet-owned': () => _pro(
    _sheetOver(_settings(), const SkProSheet()),
    pro: FakeProEntitlement(owned: true),
  ),
  // The Shinsoku Pro row heads Settings ('settings' is the owned one).
  'settings-pro-locked': () => _pro(_settings(), owned: false),
  // settings-autosave: scrolled to the post-processing card; below it the
  // Profiles section follows directly (no Save Settings button).
  'settings-autosave': () =>
      _pro(_tab(3, settings: _settingsView(reveal: ValueNotifier(1)))),
  // provider-import-01: the setup link sheet (labelled, both blocks) and a
  // Bailian-only link without a label; Settings with a relay server row.
  'provider-import': () => _pro(
    _sheetOver(
      _settings(),
      ProviderImportSheet(
        link: _importLinkFull,
        current: ProviderSettings.defaults(),
        newName: _importLinkFull.label,
      ),
    ),
  ),
  'provider-import-asr': () => _pro(
    _sheetOver(
      _settings(),
      ProviderImportSheet(
        link: const ProviderLink(
          asr: ProviderLinkAsr(
            provider: 'bailian',
            url: 'wss://example-relay.net/dashscope/api-ws/v1/inference',
            key: 'example-key-0001',
          ),
        ),
        current: ProviderSettings.defaults(),
        newName: 'example-relay.net',
      ),
    ),
  ),
  'settings-server': () => _pro(
    _tab(
      3,
      settings: _settingsView(
        scrollOffset: 420,
        settings: ProviderSettings.defaults().copyWith(
          speechProvider: 'soniox',
          sonioxApiKey: 'example-key-0000',
          sonioxRealtimeUrl:
              'wss://example-relay.net/soniox-rt/transcribe-websocket',
        ),
      ),
    ),
  ),
  // provider-configs-01: the same source again offers Update; the
  // configurations page (in use: a linked one).
  'provider-import-update': () => _pro(
    _sheetOver(
      _settings(),
      ProviderImportSheet(
        link: _importLinkFull,
        current: ProviderSettings.defaults(),
        newName: _importLinkFull.label,
        existingName: _importLinkFull.label,
      ),
    ),
  ),
  'provider-configs': () =>
      ProviderConfigsPage(configs: _sampleConfigs(), onSwitch: (_) async {}),
  // provider-import-01 r2: Settings › Recognition with "Paste setup link".
  'settings-paste': () =>
      _pro(_tab(3, settings: _settingsView(scrollOffset: 120))),
  'profile-chooser': () =>
      _pro(_sheetOver(_settings(), const ProfileChooserSheet())),
  'profile-chooser-targets': () => _pro(
    _sheetOver(_settings(), const ProfileChooserSheet(showTargets: true)),
  ),
  'profile-translate-prefill': () => _pro(
    _sheetOver(
      _settings(),
      ProfileEditorSheet(
        prefill: translateToProfile(
          lookupAppLocalizations(const Locale('en')),
          translationTargets[2],
        ),
      ),
    ),
  ),
  'profile-editor-locked': () => _pro(
    _sheetOver(_settings(), const ProfileEditorSheet(profile: _dictation)),
    owned: false,
  ),
  'field-rules-locked': () => _pro(_fieldRules(), owned: false),
  'use-in-apps-locked': () =>
      _pro(UseInAppsView(onOpenShortcuts: () async => true), owned: false),
  'nearby-locked': () => _pro(_tab(2), owned: false),
  // kb-inline-01 K5a: Settings › Keyboard with the kill switch on / off.
  'settings-keyboard': () => _keyboardSection(true),
  'settings-keyboard-off': () => _keyboardSection(false),
  // kb-inline-01 K8: "On this iPhone" — chosen without a Bailian key, chosen
  // before the download, and disabled below iOS 26.
  'settings-ondevice': _onDeviceRows,
  // zh-hant-01: Settings › Chinese output sheet (Taiwan chosen).
  'chinese-output': () =>
      _pro(_sheetOver(_settings(), const ChineseOutputSheet(value: 'tw'))),
  // polish-01 P2: Settings › Post-processing and the model browser.
  'settings-polish': () => _polishSection(_polishBailian()),
  'settings-polish-custom': () =>
      _polishSection(_polishCustom(), flagged: 'example-retired-model'),
  'settings-polish-lan': () => _polishSection(_polishLan(), cached: false),
  'polish-models': () => _sheetOver(
    _polishSection(_polishBailian()),
    _modelSheet(cached: _polishModelList()),
  ),
  'polish-models-search': () => _sheetOver(
    _polishSection(_polishBailian()),
    _modelSheet(cached: _polishModelList(), query: 'example-own'),
  ),
  'polish-models-error': () => _sheetOver(
    _polishSection(_polishBailian()),
    _modelSheet(
      error: const PolishModelsFailure(PolishModelsFailureKind.noList, 'x'),
    ),
  ),
  // kb-inline-01 K4: the keyboard stopped before a dictation was delivered.
  'record-recovered': () =>
      _record(recovered: _recovered(RecoveredPhase.ready, count: 2)),
  'record-recovered-working': () =>
      _record(recovered: _recovered(RecoveredPhase.working)),
  'record-recovered-copied': () => _record(
    recovered: _recovered(RecoveredPhase.transcribed, text: sampleTranscript),
  ),
  // A drop: the first words were already inserted; Try again comes first.
  'record-recovered-partial': () => _record(
    recovered: _recovered(
      RecoveredPhase.ready,
      partial: RecoveredPartial.inserted,
    ),
  ),
  'record-recovered-failed': () => _record(
    recovered: _recovered(
      RecoveredPhase.failed,
      error: const SocketException('example'),
    ),
  ),
};

Widget _onDeviceRows() {
  Widget row(
    OnDeviceState state, {
    required bool selected,
    String locale = 'en-US',
  }) => OnDeviceRow(
    selected: selected,
    onChanged: (_) {},
    localeId: locale,
    polishKeyPresent: false,
    preview: state,
    previewName: locale == 'zh-CN'
        ? 'Chinese (China mainland)'
        : 'English (US)',
  );
  return Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(SkSpace.l),
        children: [
          SkSection(
            label: 'Ready, no key',
            children: [row(OnDeviceState.installed, selected: true)],
          ),
          const SizedBox(height: SkSpace.xl),
          SkSection(
            label: 'Needs the download',
            children: [
              row(OnDeviceState.notInstalled, selected: true, locale: 'zh-CN'),
            ],
          ),
          const SizedBox(height: SkSpace.xl),
          SkSection(
            label: 'Older iOS',
            children: [row(OnDeviceState.needsIos26, selected: false)],
          ),
        ],
      ),
    ),
  );
}

/// The Keyboard section as Settings shows it (the real widget), on a page.
Widget _keyboardSection(bool on) => Scaffold(
  body: SafeArea(
    child: ListView(
      padding: const EdgeInsets.all(SkSpace.l),
      children: [SettingsKeyboardSection(recordInKeyboardPreview: on)],
    ),
  ),
);

Widget _fieldRules() => FieldRulesView(
  profiles: defaultVoiceProfiles,
  rules: const FieldRules({
    FieldKind.search: 'chat',
    FieldKind.email: 'review',
  }),
  onChanged: (_) async {},
);

const _nearbyProfiles = [
  NearbyProfileOption(id: 'default', label: 'Dictation'),
  NearbyProfileOption(id: 'chat', label: 'Chat'),
];

/// Scenes also rendered at the Dynamic Type review size.
const largeTextScenes = {
  'record-idle',
  'settings',
  'settings-ondevice',
  'chinese-output',
  'provider-configs',
  ..._recoveredScenes,
  ..._polishScenes,
};

/// polish-01 P2: the post-processing card and the model browser, also at
/// 200 % text.
const _polishScenes = {
  'settings-polish',
  'settings-polish-custom',
  'settings-polish-lan',
  'polish-models',
  'polish-models-search',
  'polish-models-error',
};

/// kb-inline-01 K4: the Recovered card must leave the picker and the record
/// button on screen in every posture and at 200 % text.
const _recoveredScenes = {
  'record-recovered',
  'record-recovered-working',
  'record-recovered-copied',
  'record-recovered-partial',
  'record-recovered-failed',
};

/// Scenes also rendered on the inner display with a fake fold.
const foldScenes = {
  'record-idle',
  'record-listening',
  'record-listening-live',
  'record-result',
  'record-editing',
  ..._recoveredScenes,
  'drafts-list',
  'settings',
};

/// A flat stand-in for the software keyboard over the bottom inset, so the
/// render shows what stays above it.
Widget _withKeyboard(Widget page) => Builder(
  builder: (context) {
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    final c = SkColors.of(context);
    return Stack(
      children: [
        page,
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: inset,
          child: Material(
            color: c.frame,
            child: Center(
              child: Text(
                'software keyboard (simulated)',
                style: SkType.caption.copyWith(color: c.textTertiary),
              ),
            ),
          ),
        ),
      ],
    );
  },
);

/// Simulated software keyboard height for [device] (logical points): the
/// iPhone 17 keyboard with its predictive bar; about 40 % of the height
/// elsewhere (real heights are tier B).
double keyboardHeight(String device, Size size) =>
    device.startsWith('iphone') ? 336 : (size.height * 0.4).roundToDouble();

/// Steps run after a scene settles, before the screenshot.
final sceneSetups =
    <String, Future<void> Function(WidgetTester t, String device)>{
      'record-editing': (t, device) async {
        final size = t.view.physicalSize / t.view.devicePixelRatio;
        final inset = keyboardHeight(device, size);
        // The keyboard covers the bottom safe area.
        final padding = t.view.padding;
        final keyboard = FakeViewPadding(
          bottom: inset * t.view.devicePixelRatio,
        );
        final noBottom = FakeViewPadding(
          left: padding.left,
          top: padding.top,
          right: padding.right,
        );
        t.view.padding = noBottom;
        t.view.viewInsets = keyboard;
        await t.tap(find.byKey(const ValueKey('record-transcript-field')));
        await t.pumpAndSettle();
      },
    };

// polish-01 P2 fixtures (example-* hosts only).
class _MemoryModelCache extends PolishModelCache {
  _MemoryModelCache(this.list);

  final PolishModelList? list;

  @override
  Future<PolishModelList?> read(String preset, String base) async => list;

  @override
  Future<void> write(String preset, String base, PolishModelList list) async {}
}

PolishModelList _polishModelList() => PolishModelList([
  const PolishModelInfo('example-chat-large', contextLength: 131072),
  const PolishModelInfo('example-chat-small', contextLength: 32768),
  const PolishModelInfo('example-reasoner-v2', reasoning: true),
  const PolishModelInfo('qwen-flash', contextLength: 1000000),
  const PolishModelInfo('qwen-plus'),
  const PolishModelInfo('example-asr-realtime'),
  const PolishModelInfo('example-text-embedding-v4'),
], DateTime(2026, 12, 7, 9, 30));

PolishForm _polishBailian() => PolishForm()
  ..apply(ProviderSettings.defaults().copyWith(bailianApiKey: 'example-key'));

PolishForm _polishCustom() => PolishForm()
  ..apply(
    ProviderSettings.defaults().copyWith(
      polishPreset: polishPresetCustom,
      polishApiBase: 'https://llm.example-provider.invalid',
      polishApiKey: 'example-own-key',
      polishModel: 'example-retired-model',
    ),
  );

PolishForm _polishLan() => PolishForm()
  ..apply(
    ProviderSettings.defaults().copyWith(
      polishPreset: polishPresetCustom,
      polishApiBase: 'http://192.168.1.20:11434/v1',
      polishModel: 'example-local-model',
    ),
  );

Widget _polishSection(
  PolishForm form, {
  String flagged = '',
  bool cached = true,
}) => Scaffold(
  body: SafeArea(
    child: ListView(
      padding: const EdgeInsets.all(SkSpace.l),
      children: [
        PostProcessingSection(
          form: form,
          recognitionKey: () => 'example-key',
          cache: _MemoryModelCache(cached ? _polishModelList() : null),
          loadModels: (_) async => _polishModelList().models,
          flaggedModel: flagged,
        ),
      ],
    ),
  ),
);

Widget _modelSheet({
  PolishModelList? cached,
  PolishModelsFailure? error,
  String query = '',
}) => PolishModelSheet(
  target: const PolishTarget(
    preset: polishPresetBailianCn,
    base: 'https://example-provider.invalid/v1',
    apiKey: 'example-key',
    model: 'qwen-flash',
  ),
  cached: cached == null
      ? null
      : PolishModelList(cached.models, DateTime.now()),
  current: 'qwen-flash',
  initialQuery: query,
  load: (_) async => error == null ? _polishModelList().models : throw error,
);
