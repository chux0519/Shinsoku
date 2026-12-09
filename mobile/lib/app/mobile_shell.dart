import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:shinsoku_mobile/nearby/nearby_microphone_view.dart';
import 'package:shinsoku_mobile/nearby/nearby_tab.dart';
import 'package:shinsoku_mobile/app/bridges.dart';
import 'package:shinsoku_mobile/app/live_fixture_pipeline.dart';
import 'package:shinsoku_mobile/app/recording_pipeline.dart';
import 'package:shinsoku_mobile/app/shell_scaffold.dart';
import 'package:shinsoku_mobile/features/drafts/draft_editor_page.dart';
import 'package:shinsoku_mobile/features/drafts/drafts_view.dart';
import 'package:shinsoku_mobile/features/record/record_view.dart';
import 'package:shinsoku_mobile/features/record/recovered_card.dart';
import 'package:shinsoku_mobile/features/settings/field_rules_view.dart';
import 'package:shinsoku_mobile/l10n/failure_text.dart';
import 'package:shinsoku_mobile/l10n/l10n.dart';
import 'package:shinsoku_mobile/features/settings/profile_chooser_sheet.dart';
import 'package:shinsoku_mobile/features/settings/profile_editor_sheet.dart';
import 'package:shinsoku_mobile/features/settings/provider_configs_page.dart';
import 'package:shinsoku_mobile/features/settings/provider_import_sheet.dart';
import 'package:shinsoku_mobile/features/settings/settings_view.dart';
import 'package:shinsoku_mobile/features/settings/use_in_apps_view.dart';
import 'package:shinsoku_mobile/services/active_profile.dart';
import 'package:shinsoku_mobile/services/capture_types.dart';
import 'package:shinsoku_mobile/services/field_rules.dart';
import 'package:shinsoku_mobile/services/on_device_speech.dart';
import 'package:shinsoku_mobile/services/live_transcript.dart';
import 'package:shinsoku_mobile/services/profile_reason.dart';
import 'package:shinsoku_mobile/services/recovered_dictations.dart';
import 'package:shinsoku_mobile/services/shortcuts.dart';
import 'package:shinsoku_mobile/services/smoke_test.dart';
import 'package:shinsoku_mobile/services/transcription_service.dart';
import 'package:shinsoku_mobile/services/provider_configs.dart';
import 'package:shinsoku_mobile/services/provider_link.dart';
import 'package:shinsoku_mobile/services/provider_settings.dart';
import 'package:shinsoku_mobile/services/region_defaults_store.dart';
import 'package:shinsoku_mobile/services/shared_keychain.dart';
import 'package:shinsoku_mobile/services/voice_profiles.dart';
import 'package:shinsoku_mobile/services/drafts.dart';
import 'package:shinsoku_mobile/services/latest_writer.dart';
import 'package:shinsoku_mobile/ui/ui.dart';

export 'package:shinsoku_mobile/app/recording_pipeline.dart'
    show DebugCapture, RecordingPipeline;

/// Owns everything that must survive a layout switch (DESIGN §6, invariant
/// D1): capture state, the recorder, the current transcript and status,
/// drafts and the selected pages. [ShellScaffold] below only arranges pages.
class MobileShell extends StatefulWidget {
  const MobileShell({
    this.initialDrafts = const [],
    this.initialTabIndex = 0,
    this.debugCapture,
    this.pipelineFactory,
    this.recoverySource,
    super.key,
  });

  final List<DraftEntry> initialDrafts;
  final int initialTabIndex;

  @visibleForTesting
  final DebugCapture? debugCapture;

  /// Makes each recording's pipeline instead of the microphone + provider
  /// (model tests drive live words through it). Gets the settings the
  /// microphone pipeline would use.
  @visibleForTesting
  final RecordingPipeline Function(ProviderSettings settings)? pipelineFactory;

  /// The keyboard's recovery journals (kb-inline-01 K4); defaults to the
  /// native App Group channel.
  @visibleForTesting
  final RecoveryJournalSource? recoverySource;

  @override
  State<MobileShell> createState() => _MobileShellState();
}

class _MobileShellState extends State<MobileShell> with WidgetsBindingObserver {
  final ProviderSettingsStore _providerSettingsStore = ProviderSettingsStore();
  final VoiceProfileStore _voiceProfileStore = VoiceProfileStore();
  final ActiveProfileStore _activeProfileStore = ActiveProfileStore();
  final FieldRulesStore _fieldRulesStore = FieldRulesStore();
  FieldRules _fieldRules = const FieldRules();
  final AudioRecorder _audioRecorder = AudioRecorder();

  List<VoiceProfile> _profiles = List<VoiceProfile>.of(defaultVoiceProfiles);
  late final List<DraftEntry> _drafts;

  /// The draft the Record screen's text belongs to (L3).
  DraftEntry? _recordDraft;

  late int _tabIndex;

  /// The page in the second pane on regular widths (1–3); follows the last
  /// non-Record page picked anywhere.
  int _secondaryTab = 1;

  /// The profile resolved when the current recording started (PR1); used
  /// for the transcript even if the selection changes mid-recording.
  VoiceProfile? _recordingProfile;
  CaptureState _captureState = CaptureState.idle;
  bool _microphoneAllowed = false;
  bool _keyboardExtensionEnabled = false;
  bool _cloudProcessingEnabled = false;
  bool _providerSettingsLoading = true;

  /// S4: false until the stored settings were read once. Until then the form
  /// shows defaults, so nothing may be stored (it would replace the keys).
  bool _providerSettingsLoaded = false;

  /// settings-autosave S1: every provider-settings store goes through here
  /// (Settings on each change, profiles turning post-processing on).
  /// S4: each value carries whether it was made on loaded settings.
  late final _providerSettingsWriter =
      LatestWriter<({ProviderSettings settings, bool onLoaded})>(
        _storeProviderSettings,
      );
  ProviderSettings _providerSettings = ProviderSettings.defaults();

  /// provider-configs-01: the service configurations (C1–C4). Its lock also
  /// serializes every provider-settings store, so the active entry follows
  /// the live settings.
  late final _providerConfigs = ProviderConfigs(live: _ShellLiveSettings(this));

  /// The configuration and recognition provider of the current recording,
  /// for its draft (resolved at the start, like the profile).
  ({String config, String provider})? _recordingSource;

  /// What the keychain holds as far as this shell knows (last read or
  /// stored); a failed all-or-nothing store (a setup link) writes it back.
  ProviderSettings? _storedProviderSettings;

  /// provider-import-01: a setup link being handled, and the last one shown
  /// (the host can deliver one link more than once).
  bool _importingLink = false;
  ({String link, DateTime at})? _lastImportLink;
  SmokeTestStatus? _smokeTestStatus;

  /// The current (or last) recording; one per recording.
  RecordingPipeline? _pipeline;

  /// Completes when [_pipeline] has started (or failed to).
  Future<void>? _pipelineStarted;

  /// What the Record area shows: the pipeline's live text, then the result
  /// or the words kept from a failed recording.
  final _live = ValueNotifier<LiveTranscript>(LiveTranscript.idle);

  final _recordKey = GlobalKey<RecordViewState>();

  /// Bumped when Drafts edits the Record screen's draft, so the area shows
  /// the new text (one source: the draft).
  RecordExternalEdit? _recordExternalEdit;

  /// DEBUG only: `-ShinsokuSceneLiveFixture <name>` replays this fixture
  /// instead of the microphone and provider.
  LiveFixture? _liveFixture;

  /// Active profile per the profile-01 precedence (the app has no field
  /// rule or keyboard session, so: stored selection, else default).
  VoiceProfile get _activeProfile =>
      resolveActive(_activeProfileStore.selection, _profiles).profile;

  /// Completes once the launch profile load (and field-rules sync) is done.
  Future<void> _profilesLoaded = Future<void>.value();

  /// Completes once the launch provider settings load is done.
  Future<void> _providerSettingsReady = Future<void>.value();

  /// kb-inline-01 K4 (KB3): dictations the keyboard left undelivered.
  late final RecoveredDictations _recovered;

  /// The Settings sub-page a `<scheme>://settings/<page>` link pushed and that is still open.
  String? _linkedSettingsPage;

  int get _selectedProfileIndex {
    final id = _activeProfile.id;
    final index = _profiles.indexWhere((profile) => profile.id == id);
    return index < 0 ? 0 : index;
  }

  @override
  void initState() {
    super.initState();

    _drafts = List<DraftEntry>.of(widget.initialDrafts);
    _tabIndex = widget.initialTabIndex.clamp(0, 3);
    if (_tabIndex > 0) _secondaryTab = _tabIndex;

    WidgetsBinding.instance.addObserver(this);
    DeepLinkBridge.channel.setMethodCallHandler(_handleDeepLinkMethodCall);
    unawaited(_consumeInitialDeepLink());
    if (SmokeTestConfig.mode == 'soniox') {
      unawaited(_runSonioxSmokeTest());
    } else if (SmokeTestConfig.mode == 'bailian') {
      unawaited(_runBailianSmokeTest());
    }
    // kb-inline-01 K2: move provider settings and profiles into the keychain
    // group shared with the keyboard first (KB6; never throws, idempotent).
    // i18n-01 I3: then a fresh install gets its region defaults written before
    // anything reads the settings (R1–R3); never throws.
    final locales = WidgetsBinding.instance.platformDispatcher.locales;
    final regionReady = SharedKeychain.instance
        .migrate()
        .then((report) => debugPrint('SHINSOKU_KEYCHAIN $report'))
        .then((_) => const RegionDefaultsStore().applyOnce(locales: locales));
    _providerSettingsReady = regionReady.then((_) => _loadProviderSettings());
    _profilesLoaded = regionReady.then((_) => _loadVoiceProfiles());
    unawaited(_refreshMicrophonePermission());
    if (kDebugMode) unawaited(_loadLiveFixture());
    _recovered = RecoveredDictations(
      source: widget.recoverySource ?? const RecoveryJournalChannel(),
      transcribe: _transcribeRecovered,
      makeLatest: _insertRecovered,
      copy: _copyRecovered,
    );
    _recovered.addListener(_recoveredChanged);
    unawaited(_profilesLoaded.then((_) => _recovered.refresh()));
  }

  /// The card comes and goes with the first journal.
  bool _hadRecovered = false;
  void _recoveredChanged() {
    final has = _recovered.current != null;
    if (has != _hadRecovered && mounted) setState(() => _hadRecovered = has);
  }

  /// A recovered journal's profile when it still exists, else the active one.
  VoiceProfile _recoveredProfile(RecoveredDictation d) => _profiles.firstWhere(
    (p) => p.id == d.profileId,
    orElse: () => _activeProfile,
  );

  /// The current provider settings and the profile's polishing (the same
  /// batch path as a finished WAV recording).
  Future<String> _transcribeRecovered(
    Uint8List wav,
    RecoveredDictation d,
  ) async {
    await _providerSettingsReady;
    final service = RealTranscriptionService(settings: _providerSettings)
      ..onModelUnavailable = flagPolishModelUnavailable;
    try {
      final result = await service.transcribe(
        wavBytes: wav,
        profile: _recoveredProfile(d),
      );
      return result.text;
    } finally {
      service.dispose();
    }
  }

  /// Insert: a draft, published as the keyboard's latest and the clipboard.
  Future<void> _insertRecovered(String text, RecoveredDictation d) async {
    final profile = _recoveredProfile(d);
    final draft = DraftEntry(
      text: text.trim(),
      profileName: profile.name,
      createdAt: DateTime.now(),
      commitSuffix: profile.commitSuffix,
    );
    if (!mounted) return;
    setState(() => _drafts.insert(0, draft));
    // Throws when publishing fails: the journal is then kept (KB3).
    await KeyboardBridge.publishText(draft.publishText);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.recoveredInserted)));
  }

  Future<void> _copyRecovered(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.recoveredCopied)));
  }

  Future<void> _loadLiveFixture() async {
    final fixture = await LiveFixture.fromLaunchArgument();
    if (fixture == null || !mounted) return;
    debugPrint('SHINSOKU_LIVE_FIXTURE ${fixture.name}');
    setState(() => _liveFixture = fixture);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    DeepLinkBridge.channel.setMethodCallHandler(null);
    _recovered.removeListener(_recoveredChanged);
    _recovered.dispose();
    _providerConfigs.dispose();
    _pipeline?.live.removeListener(_onPipelineLive);
    unawaited(_pipeline?.dispose());
    _live.dispose();
    unawaited(_audioRecorder.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshActiveProfile());
      unawaited(_consumeInitialDeepLink());
      unawaited(_recovered.refresh());
      // S4: e.g. launched in the background before first unlock.
      if (!_providerSettingsLoaded) {
        unawaited(_loadProviderSettings());
      } else if (!_providerConfigs.loaded) {
        unawaited(_providerConfigs.load());
      }
    }
  }

  Future<dynamic> _handleDeepLinkMethodCall(MethodCall call) async {
    if (call.method == 'openURL' && call.arguments is String) {
      await _handleDeepLink(call.arguments as String);
    }
  }

  Future<void> _consumeInitialDeepLink() async {
    try {
      final url = await DeepLinkBridge.channel.invokeMethod<String>(
        'consumeInitialURL',
      );
      if (url != null) {
        await _handleDeepLink(url);
      }
    } catch (_) {
      // Deep links are best-effort; normal app launch should continue.
    }
  }

  Future<void> _handleDeepLink(String value) async {
    final uri = Uri.tryParse(value);
    if (uri == null || !await DeepLinkBridge.isAppLink(uri)) {
      return;
    }
    if (uri.host == 'dictation' || uri.pathSegments.contains('dictation')) {
      // PR1: the keyboard passes the profile it showed.
      await _handleKeyboardRecordRequest(uri.queryParameters['profile']);
    } else if (uri.host == 'settings' &&
        uri.pathSegments.length == 1 &&
        uri.pathSegments.single == 'post-processing') {
      if (!mounted) return;
      if (_linkedSettingsPage != null) {
        Navigator.of(context).popUntil((route) => route.isFirst);
        _linkedSettingsPage = null;
      }
      _selectTab(3);
      _revealPostProcessing.value++;
    } else if (uri.host == 'settings' && uri.pathSegments.length == 1) {
      await _openSettingsPage(uri.pathSegments.single);
    } else if (uri.host == 'setup') {
      // Not awaited: the host's openURL call returns now, not on Import.
      unawaited(_importProviderLink(uri));
    }
  }

  /// provider-import-01 / provider-configs-01: `<scheme>://setup?c=…` →
  /// confirm sheet → a new configuration (Add and use / Add only), or Update
  /// of the one from the same source; never overwrites the one in use (C2).
  /// S4/C3: waits for the launch read; settings or list still unread
  /// (keychain locked) → read once more, else refused with a message and
  /// nothing changes. A failed store keeps everything as it was and says so.
  Future<void> _importProviderLink(Uri uri, {bool pasted = false}) async {
    if (!mounted || _importingLink) return;
    final raw = uri.toString();
    final last = _lastImportLink;
    // A paste is one deliberate tap: never dropped as a repeat delivery.
    if (!pasted &&
        last != null &&
        last.link == raw &&
        DateTime.now().difference(last.at) < const Duration(seconds: 10)) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) =>
        messenger.showSnackBar(SnackBar(content: Text(text)));
    final l = context.l10n;
    final link = readProviderLinkOrSay(uri, l, say);
    if (link == null) return;
    _importingLink = true;
    try {
      if (!await _providerConfigsReady()) {
        say(l.providerImportNotLoaded);
        return;
      }
      if (!mounted) return;
      _lastImportLink = (link: raw, at: DateTime.now());
      final existing = _providerConfigs.sameOrigin(link);
      final newName = link.label.isNotEmpty
          ? link.label
          : providerLinkOriginHost(link);
      final choice = await showProviderImportSheet(
        context,
        link: link,
        current: existing == null
            ? _providerSettings
            : applyConfigValues(_providerSettings, existing.values),
        newName: newName,
        existingName: existing == null ? null : providerConfigName(l, existing),
      );
      if (choice == null || !mounted) return;
      final ProviderSettings next;
      try {
        next = switch (choice) {
          ProviderImportChoice.update => await _providerConfigs.updateFromLink(
            existing!.id,
            link,
          ),
          ProviderImportChoice.addAndUse => await _providerConfigs.addFromLink(
            link,
            use: true,
          ),
          ProviderImportChoice.addOnly => await _providerConfigs.addFromLink(
            link,
            use: false,
          ),
        };
      } catch (_) {
        say(l.providerImportFailed);
        return;
      }
      if (choice == ProviderImportChoice.addOnly) {
        say(l.providerImportAdded(newName));
        return;
      }
      _publishProviderSettings(next);
      say(
        l.providerConfigSwitched(
          existing == null ? newName : providerConfigName(l, existing),
        ),
      );
      _selectTab(3);
      _revealRecognition.value++;
    } finally {
      _importingLink = false;
    }
  }

  /// C3: true once the stored settings and the configuration list were read
  /// (waits for the launch read, then reads once more if needed).
  Future<bool> _providerConfigsReady() async {
    await _providerSettingsReady;
    if (!_providerSettingsLoaded && !await _loadProviderSettings()) {
      return false;
    }
    if (!_providerConfigs.loaded) await _providerConfigs.load();
    return _providerConfigs.loaded;
  }

  /// Settings shows [settings] (stored by a configuration operation).
  void _publishProviderSettings(ProviderSettings settings) {
    if (!mounted) return;
    setState(() {
      _providerSettings = settings;
      _cloudProcessingEnabled = settings.activeProviderConfigured;
    });
  }

  /// provider-configs-01: Settings › Service configuration › tap (C2). A
  /// failed store keeps the previous configuration in use and says so.
  Future<void> _switchProviderConfig(String id) async {
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
    final l = context.l10n;
    if (!await _providerConfigsReady()) {
      say(l.providerImportNotLoaded);
      return;
    }
    final list = _providerConfigs.list!;
    final target = list.byId(id);
    if (target == null) return;
    try {
      _publishProviderSettings(await _providerConfigs.switchTo(id));
    } catch (_) {
      say(l.providerConfigSwitchFailed(providerConfigName(l, list.active)));
      return;
    }
    say(l.providerConfigSwitched(providerConfigName(l, target)));
  }

  /// provider-import-01 r2: Settings › "Paste setup link". Reads the
  /// clipboard only here, on the tap (chat apps' in-app browsers can't open
  /// the app's scheme, so the page copies the link instead). A setup link
  /// → the same confirm sheet as the deep link; anything else → a message.
  Future<void> _pasteSetupLink() async {
    final messenger = ScaffoldMessenger.of(context);
    final l = context.l10n;
    String? text;
    try {
      text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    } catch (_) {
      text = null;
    }
    final uri = text == null
        ? null
        : extractSetupLink(text, scheme: await DeepLinkBridge.scheme());
    if (!mounted) return;
    if (uri == null) {
      messenger.showSnackBar(SnackBar(content: Text(l.providerPasteNone)));
      return;
    }
    await _importProviderLink(uri, pasted: true);
  }

  /// Sub-pages reachable by `<scheme>://settings/<page>` (scheme per flavor). Unknown pages are ignored.
  static const settingsLinkPages = {
    'field-rules',
    'use-in-apps',
    // provider-configs-01 (scenes open it without scrolling, M07).
    'service-configs',
  };

  /// polish-01: `<scheme>://settings/post-processing` selects Settings and
  /// scrolls to the post-processing card (a removed model's warning).
  final _revealPostProcessing = ValueNotifier<int>(0);

  /// provider-import-01: after an import, Settings scrolls to the recognition
  /// provider's card (the server row shows there).
  final _revealRecognition = ValueNotifier<int>(0);

  /// `<scheme>://settings/field-rules` and `<scheme>://settings/use-in-apps`: select the Settings tab and push
  /// the page, as tapping its row does. The host can deliver one link more than once (openURL, its retry,
  /// consumeInitialURL), so a link for the page already open is ignored.
  Future<void> _openSettingsPage(String page) async {
    if (!settingsLinkPages.contains(page) || _linkedSettingsPage == page) {
      return;
    }
    await _profilesLoaded;
    if (!mounted || _linkedSettingsPage == page) {
      return;
    }
    final navigator = Navigator.of(context);
    if (_linkedSettingsPage != null) {
      navigator.popUntil((route) => route.isFirst);
    }
    _selectTab(3);
    _linkedSettingsPage = page;
    // Not awaited: the host's openURL call returns now, not when the page closes.
    unawaited(
      navigator
          .push(
            MaterialPageRoute<void>(
              builder: (context) => switch (page) {
                'field-rules' => FieldRulesView(
                  profiles: _profiles,
                  rules: _fieldRules,
                  onChanged: _saveFieldRules,
                ),
                'service-configs' => ProviderConfigsPage(
                  configs: _providerConfigs,
                  onSwitch: _switchProviderConfig,
                ),
                _ => UseInAppsView.withSystemVersion(
                  onOpenShortcuts: openShortcutsApp,
                ),
              },
            ),
          )
          .whenComplete(() {
            if (_linkedSettingsPage == page) _linkedSettingsPage = null;
          }),
    );
  }

  Future<void> _handleKeyboardRecordRequest(String? profileId) async {
    if (!mounted) {
      return;
    }
    setState(() {
      _tabIndex = 0;
    });

    if (_captureState != CaptureState.idle) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.shellAlreadyRecording)),
      );
      return;
    }

    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted || _captureState != CaptureState.idle) {
      return;
    }
    await _startRecording(requestedProfileId: profileId);
  }

  void _selectTab(int index) {
    setState(() {
      _tabIndex = index;
      if (index > 0) _secondaryTab = index;
    });
  }

  bool _profileNeedsPostProcessing(VoiceProfile profile) {
    return profile.id != 'review' && profile.intent.trim().isNotEmpty;
  }

  Future<void> _selectProfile(int index) async {
    final profile = _profiles[index];
    final pick = _activeProfileStore.selectManually(profile.id);
    setState(() {});
    await pick;
    await _ensurePostProcessingForProfile(profile);
  }

  /// The keyboard or an App Intent may have changed the selection.
  Future<void> _refreshActiveProfile() async {
    await _activeProfileStore.refresh();
    if (mounted) setState(() {});
  }

  Future<void> _ensurePostProcessingForProfile(VoiceProfile profile) async {
    if (!_profileNeedsPostProcessing(profile) ||
        _providerSettings.textTransformEnabled) {
      return;
    }

    final settings = _providerSettings.copyWith(textTransformEnabled: true);
    try {
      await _saveProviderSettings(settings);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.shellPostProcessingEnabled(profile.name)),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.shellPostProcessingNotSaved(
              describeFailure(context.l10n, error),
            ),
          ),
        ),
      );
    }
  }

  /// Publishes [text] as the keyboard's latest (App Group) and the
  /// clipboard; [message] (if any) confirms it in a snack bar.
  Future<void> _publishTextWithFeedback(String text, {String? message}) async {
    try {
      await KeyboardBridge.publishText(text);
      if (!mounted || message == null) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.shellClipboardFailed(
              describeFailure(context.l10n, error),
            ),
          ),
        ),
      );
    }
  }

  Future<void> _toggleCapture() async {
    switch (_captureState) {
      case CaptureState.idle:
        await _startRecording();
      case CaptureState.listening:
        await _stopRecording();
      case CaptureState.processing:
        // The result is on its way; the button shows progress.
        return;
    }
  }

  /// A stand-in for the microphone and provider (widget tests, the DEBUG
  /// live fixture): no permission or key checks.
  bool get _simulatedCapture =>
      widget.debugCapture != null ||
      widget.pipelineFactory != null ||
      _liveFixture != null;

  /// provider-configs-01: what a new draft records (configuration name in
  /// the UI's language, recognition provider). Null before the list is read.
  ({String config, String provider})? _currentSource() {
    final list = _providerConfigs.list;
    if (list == null) return null;
    return (
      config: providerConfigName(context.l10n, list.active),
      provider: _providerSettings.speechProvider,
    );
  }

  RecordingPipeline _newPipeline() {
    final debug = widget.debugCapture;
    if (debug != null) return DebugCapturePipeline(debug);
    final factory = widget.pipelineFactory;
    if (factory != null) return factory(_providerSettings);
    final fixture = _liveFixture;
    if (kDebugMode && fixture != null) {
      return LiveFixturePipeline(
        fixture,
        chineseOutput: _providerSettings.chineseOutput,
      );
    }
    return MicrophonePipeline(
      settings: _providerSettings,
      recorder: _audioRecorder,
    );
  }

  void _onPipelineLive() {
    final pipeline = _pipeline;
    if (pipeline == null) return;
    final value = pipeline.live.value;
    _live.value = value;
    // The provider dropped while the user is still talking: stop now, keep
    // what was heard (L2).
    if (value.phase == LivePhase.failed &&
        _captureState == CaptureState.listening) {
      unawaited(_stopRecording());
    }
  }

  Future<void> _releasePipeline() async {
    final old = _pipeline;
    _pipeline = null;
    old?.live.removeListener(_onPipelineLive);
    await old?.dispose();
  }

  Future<void> _startRecording({String? requestedProfileId}) async {
    if (_captureState != CaptureState.idle) return;
    // L3/L4: unsaved Record edits (IME composition committed) go into their
    // draft before the area is reused, however the recording was started.
    _recordKey.currentState?.keepEdits();
    // PR1: resolve once, at the tap: the profile the keyboard showed, else
    // the shared selection. (DebugCapture widget tests have no host.)
    if (widget.debugCapture == null) await _refreshActiveProfile();
    if (!mounted || _captureState != CaptureState.idle) return;
    final profile = profileForRecordStart(
      _activeProfileStore.selection,
      _profiles,
      requestedProfileId: requestedProfileId,
    );
    if (!_simulatedCapture && !await _microphoneAndProviderReady()) return;
    if (!mounted || _captureState != CaptureState.idle) return;

    await _releasePipeline();
    final pipeline = _newPipeline();
    _pipeline = pipeline;
    pipeline.live.addListener(_onPipelineLive);
    setState(() {
      _captureState = CaptureState.listening;
      _recordingProfile = profile;
      _recordingSource = _currentSource();
      _smokeTestStatus = null;
    });
    final started = pipeline.start();
    _pipelineStarted = started.then((_) {}, onError: (_) {});
    try {
      await started;
    } catch (error) {
      if (!mounted || !identical(_pipeline, pipeline)) return;
      // Nothing was recorded yet; the area keeps nothing new.
      await _finishFailed(
        pipeline,
        error,
        label: context.l10n.recordFailed,
        profile: profile,
      );
      return;
    }
    if (mounted && !_simulatedCapture) {
      setState(() {
        _microphoneAllowed = true;
        // K8: offline with a cloud provider → on this iPhone, no polish.
        if (pipeline is MicrophonePipeline && pipeline.offlineOnDevice) {
          _smokeTestStatus = SmokeTestStatus(
            label: context.l10n.recordStatusListening,
            detail: context.l10n.recordOfflineOnDevice,
          );
        }
      });
    }
  }

  Future<bool> _microphoneAndProviderReady() async {
    final permission = await Permission.microphone.request();
    final hasPermission = permission.isGranted || permission.isLimited;
    if (!hasPermission) {
      if (!mounted) return false;
      setState(() {
        _microphoneAllowed = false;
        _smokeTestStatus = SmokeTestStatus(
          label: context.l10n.recordMicOffLabel,
          detail: context.l10n.recordMicOffDetail,
          failed: true,
          finished: true,
          fix: StatusFix.microphone,
        );
      });
      return false;
    }

    final recorderReady = await _audioRecorder.hasPermission(request: false);
    if (!recorderReady) {
      if (!mounted) return false;
      setState(() {
        _microphoneAllowed = false;
        _smokeTestStatus = SmokeTestStatus(
          label: context.l10n.recordFailed,
          detail: context.l10n.recordRecorderNotReady,
          failed: true,
          finished: true,
        );
      });
      return false;
    }

    if (!await OnDeviceSpeech.instance.canStart(_providerSettings)) {
      if (!mounted) return false;
      setState(() {
        _microphoneAllowed = true;
        _smokeTestStatus = SmokeTestStatus(
          label: context.l10n.recordKeyRequiredLabel,
          detail: context.l10n.recordKeyRequiredDetail,
          failed: true,
          finished: true,
          fix: StatusFix.providerSettings,
        );
      });
      return false;
    }
    return true;
  }

  Future<void> _stopRecording() async {
    final pipeline = _pipeline;
    if (pipeline == null || _captureState != CaptureState.listening) return;
    final profile = _recordingProfile ?? _activeProfile;
    _recordingProfile = null;
    setState(() {
      _captureState = CaptureState.processing;
      _smokeTestStatus = SmokeTestStatus(
        label: context.l10n.recordStatusTranscribing,
        detail: context.l10n.recordTranscribingDetail,
      );
    });

    // Stop tapped while the provider is still connecting: let it finish.
    await _pipelineStarted;
    if (!mounted ||
        !identical(_pipeline, pipeline) ||
        _captureState != CaptureState.processing) {
      return;
    }
    final RealTranscriptionResult result;
    try {
      result = await pipeline.stop(profile);
    } catch (error) {
      if (!mounted || !identical(_pipeline, pipeline)) return;
      await _finishFailed(
        pipeline,
        error,
        label: context.l10n.recordStopped,
        profile: profile,
      );
      return;
    }
    if (!mounted || !identical(_pipeline, pipeline)) return;
    debugPrint('SHINSOKU_RECORDING_E2E ${result.detail}');
    // The draft holds the plain text; the profile's suffix is added when it
    // is published or copied (decision 2026-11-19).
    final source = _recordingSource;
    final draft = DraftEntry(
      text: result.text.trim(),
      profileName: result.provider,
      createdAt: DateTime.now(),
      commitSuffix: profile.commitSuffix,
      configName: source?.config ?? '',
      recognitionProvider: source?.provider ?? '',
    );
    pipeline.live.removeListener(_onPipelineLive);
    setState(() {
      _captureState = CaptureState.idle;
      _drafts.insert(0, draft);
      _recordDraft = draft;
      _live.value = pipeline.live.value.phase == LivePhase.done
          ? pipeline.live.value
          : LiveTranscript(committed: draft.text, phase: LivePhase.done);
      _smokeTestStatus = SmokeTestStatus(
        label: context.l10n.recordTranscribed,
        detail: result.detail,
        transcript: draft.text,
        finished: true,
      );
    });
    // Coordinator decision 2026-11-19: each new result is still published
    // to the keyboard and the clipboard. The status line says so; a snack
    // bar would cover Copy and Done.
    await _publishTextWithFeedback(draft.publishText);
  }

  /// A failed recording: whatever was heard (committed + pending) becomes
  /// this recording's draft, shown editable in the area; nothing is lost
  /// (L2/L3). The status line says why and offers to record again.
  Future<void> _finishFailed(
    RecordingPipeline pipeline,
    Object error, {
    required String label,
    required VoiceProfile profile,
  }) async {
    pipeline.live.removeListener(_onPipelineLive);
    final heard = pipeline.live.value.text.trim();
    final draft = heard.isEmpty
        ? null
        : DraftEntry(
            text: heard,
            profileName: profile.name,
            createdAt: DateTime.now(),
            commitSuffix: profile.commitSuffix,
            configName: _recordingSource?.config ?? '',
            recognitionProvider: _recordingSource?.provider ?? '',
          );
    setState(() {
      _captureState = CaptureState.idle;
      _tabIndex = 0;
      if (draft != null) {
        _drafts.insert(0, draft);
        _recordDraft = draft;
      }
      _live.value = LiveTranscript(
        committed: heard,
        phase: LivePhase.failed,
        error: error.toString(),
      );
      final reason = describeFailure(context.l10n, error);
      _smokeTestStatus = SmokeTestStatus(
        label: label,
        detail: draft == null
            ? reason
            : '${context.l10n.recordHeardTextKept} $reason',
        failed: true,
        finished: true,
        fix: StatusFix.retry,
      );
    });
  }

  Future<void> _refreshMicrophonePermission() async {
    final status = await Permission.microphone.status;
    if (!mounted) {
      return;
    }
    setState(() {
      _microphoneAllowed = status.isGranted || status.isLimited;
    });
  }

  Future<void> _handleMicrophoneSettingsPressed() async {
    final status = await Permission.microphone.request();
    if (status.isPermanentlyDenied || status.isRestricted) {
      await openAppSettings();
    }
    await _refreshMicrophonePermission();
  }

  void _deleteDraft(DraftEntry draft) {
    final index = _drafts.indexOf(draft);
    if (index < 0) {
      return;
    }
    setState(() {
      _drafts.removeAt(index);
    });
    // DESIGN §7: swipe to delete with undo.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.l10n.draftsDeleted),
          action: SnackBarAction(
            label: context.l10n.commonUndo,
            onPressed: () {
              if (!mounted || _drafts.contains(draft)) {
                return;
              }
              setState(() {
                _drafts.insert(index.clamp(0, _drafts.length), draft);
              });
            },
          ),
        ),
      );
  }

  /// Replaces [draft] in place (same slot, L3) and returns the new entry,
  /// or null when it is gone.
  DraftEntry? _replaceDraft(DraftEntry draft, String text) {
    final index = _drafts.indexOf(draft);
    if (index < 0) return null;
    final updated = draft.copyWith(text: text);
    setState(() {
      _drafts[index] = updated;
      if (identical(_recordDraft, draft)) _recordDraft = updated;
    });
    return updated;
  }

  /// Record › Done: the edit goes into this recording's draft (L3); text
  /// typed without a recording, or into a deleted draft, makes one.
  void _saveRecordText(String text) {
    final current = _recordDraft;
    if (current != null && _replaceDraft(current, text) != null) return;
    final draft = DraftEntry(
      text: text,
      profileName: _activeProfile.name,
      createdAt: DateTime.now(),
      commitSuffix: _activeProfile.commitSuffix,
    );
    setState(() {
      _drafts.insert(0, draft);
      _recordDraft = draft;
    });
  }

  /// The Record text as Insert and the clipboard get it: with the suffix of
  /// the profile its draft was recorded with.
  String _recordPublishText(String text) =>
      withCommitSuffix(text, _recordDraft?.commitSuffix ?? CommitSuffix.none);

  void _copyRecordText(String text) {
    _saveRecordText(text);
    unawaited(
      _publishTextWithFeedback(
        _recordPublishText(text),
        message: context.l10n.recordCopied,
      ),
    );
  }

  /// Record › Done after an edit: saved into the same draft and republished
  /// as the keyboard's latest and the clipboard (coordinator decision
  /// 2026-11-19); the status line says so.
  void _doneRecordText(String text) {
    _saveRecordText(text);
    setState(() {
      _smokeTestStatus = SmokeTestStatus(
        label: context.l10n.recordSavedInsert,
        detail: '',
        finished: true,
      );
    });
    unawaited(_publishTextWithFeedback(_recordPublishText(text)));
  }

  Future<void> _showDraftEditor(DraftEntry tapped) async {
    var draft = tapped;
    if (identical(draft, _recordDraft)) {
      // Unsaved Record edits first, so the editor opens on the newest text.
      _recordKey.currentState?.keepEdits();
      draft = _recordDraft ?? draft;
    }
    var current = draft;
    void save(String text) {
      final isRecordDraft = identical(current, _recordDraft);
      final updated = _replaceDraft(current, text);
      if (updated == null) return;
      current = updated;
      // One source: the Record area follows its draft (decision 2026-11-19).
      if (isRecordDraft) {
        setState(() {
          _recordExternalEdit = RecordExternalEdit(
            (_recordExternalEdit?.revision ?? 0) + 1,
            text,
          );
        });
      }
    }

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => DraftEditorPage(
          draft: draft,
          onSave: save,
          onCopy: (text) {
            save(text);
            unawaited(
              _publishTextWithFeedback(
                withCommitSuffix(text, current.commitSuffix),
                message: context.l10n.recordCopied,
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _loadVoiceProfiles() async {
    final profiles = await _voiceProfileStore.load();
    // Migration + launch sync: publish ids/names, keep or create the shared
    // selection (idempotent).
    await _activeProfileStore.sync(profiles);
    final rules = await _fieldRulesStore.pruneTo(profiles.map((p) => p.id));
    await _fieldRulesStore.mirror(rules);
    if (!mounted) {
      return;
    }
    setState(() {
      _profiles = profiles;
      _fieldRules = rules;
    });
  }

  Future<void> _saveFieldRules(FieldRules rules) async {
    await _fieldRulesStore.save(rules);
    if (mounted) setState(() => _fieldRules = rules);
  }

  Future<void> _saveVoiceProfiles(List<VoiceProfile> profiles) async {
    await _voiceProfileStore.save(profiles);
    // PR3: republish and repair a selection that points at a deleted id.
    await _activeProfileStore.sync(profiles);
    // Deleting a profile removes the field rules that point to it.
    final rules = await _fieldRulesStore.pruneTo(profiles.map((p) => p.id));
    if (!mounted) {
      return;
    }
    setState(() {
      _profiles = profiles;
      _fieldRules = rules;
    });
  }

  Future<void> _upsertVoiceProfile(VoiceProfile profile) async {
    final profiles = List<VoiceProfile>.of(_profiles);
    final index = profiles.indexWhere((item) => item.id == profile.id);
    if (index >= 0) {
      profiles[index] = profile;
      await _saveVoiceProfiles(profiles);
      if (index == _selectedProfileIndex) {
        await _ensurePostProcessingForProfile(profile);
      }
      return;
    }
    profiles.add(profile);
    await _saveVoiceProfiles(profiles);
    await _activeProfileStore.selectManually(profile.id);
    if (!mounted) {
      return;
    }
    setState(() {});
    await _ensurePostProcessingForProfile(profile);
  }

  Future<void> _deleteVoiceProfile(VoiceProfile profile) async {
    if (_profiles.length <= 1) {
      return;
    }
    final profiles = _profiles.where((item) => item.id != profile.id).toList();
    await _saveVoiceProfiles(profiles);
  }

  /// Add profile: the Blank / Translate to… chooser, then the new-profile
  /// editor (prefilled for a translation; nothing is stored until Save).
  Future<void> _addVoiceProfile() async {
    final choice = await showProfileChooser(context);
    if (choice == null || !mounted) {
      return;
    }
    final target = choice.target;
    await _showVoiceProfileEditor(
      prefill: target == null ? null : translateToProfile(context.l10n, target),
    );
  }

  Future<void> _showVoiceProfileEditor({
    VoiceProfile? profile,
    VoiceProfile? prefill,
  }) async {
    final result = await showProfileEditor(
      context,
      profile: profile,
      prefill: prefill,
      canDelete: profile != null && _profiles.length > 1,
    );
    if (result == null || !mounted) {
      return;
    }
    if (result.delete) {
      await _confirmDeleteVoiceProfile(profile!);
      return;
    }
    if (result.duplicate) {
      await _showVoiceProfileEditor(
        prefill: profile!.copyWith(
          name: context.l10n.profileCopyName(profile.name),
        ),
      );
      return;
    }
    await _upsertVoiceProfile(result.profile!);
  }

  Future<void> _confirmDeleteVoiceProfile(VoiceProfile profile) async {
    if (_profiles.length <= 1) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.profileKeepOne)));
      return;
    }
    final confirmed = await showSkConfirm(
      context: context,
      title: context.l10n.profileDelete,
      message: context.l10n.profileDeleteConfirm(profile.name),
      confirmLabel: context.l10n.commonDelete,
      destructive: true,
    );
    if (confirmed) {
      await _deleteVoiceProfile(profile);
    }
  }

  /// Reads the stored settings; false when the keychain could not be read.
  Future<bool> _loadProviderSettings() async {
    try {
      final settings = await _providerSettingsStore.load();
      _providerSettingsLoaded = true;
      _storedProviderSettings = settings;
      if (mounted) {
        setState(() {
          _providerSettings = settings;
          _providerSettingsLoading = false;
          _cloudProcessingEnabled = settings.activeProviderConfigured;
        });
      }
      // C3/C4: the list only after the settings were read (never throws;
      // an unreadable list is retried on resume).
      await _providerConfigs.load();
      return true;
    } catch (_) {
      if (!mounted) {
        return false;
      }
      setState(() {
        _providerSettingsLoading = false;
      });
      return false;
    }
  }

  /// Stores [settings] (serialized, last value wins). Throws when storing
  /// fails; the shell's settings then stay what was last stored.
  Future<void> _saveProviderSettings(ProviderSettings settings) =>
      _providerSettingsWriter.write((
        settings: settings,
        onLoaded: _providerSettingsLoaded,
      ));

  Future<void> _storeProviderSettings(
    ({ProviderSettings settings, bool onLoaded}) change,
  ) async {
    final settings = change.settings;
    // Never race the launch load (it would replace what is stored here).
    await _providerSettingsReady;
    // S4: never store a change made on the defaults shown before the stored
    // settings were read (launch still loading, or the read failed): it would
    // replace the stored keys. Read again if needed; once read, Settings shows
    // the stored values and this change is dropped (the snackbar says so).
    if (!change.onLoaded) {
      final loaded = _providerSettingsLoaded || await _loadProviderSettings();
      throw ProviderSettingsNotLoaded(reloaded: loaded);
    }
    // C1: inside the configurations' lock; the active entry follows.
    await _providerConfigs.storeLive(settings, () async {
      // Also clears a stale "model unavailable" flag (polish-01).
      await _providerSettingsStore.save(settings);
      _storedProviderSettings = settings;
    });
    // A newer value is queued: Settings shows that one already; publishing
    // this one would hand the form an older value.
    if (!mounted || _providerSettingsWriter.hasQueued) return;
    setState(() {
      _providerSettings = settings;
      _cloudProcessingEnabled = settings.activeProviderConfigured;
    });
  }

  // i18n-ignore-start: developer smoke tests (SHINSOKU_SMOKE_TEST), English only.
  Future<void> _runSonioxSmokeTest() async {
    setState(() {
      _captureState = CaptureState.processing;
      _smokeTestStatus = const SmokeTestStatus(
        label: 'Real Soniox smoke test',
        detail: 'Streaming public WAV audio to Soniox from the iOS simulator.',
      );
    });

    try {
      final saved = await _providerSettingsStore.load();
      final result = await SonioxSmokeTestRunner(
        apiKey: saved.sonioxApiKey,
        audioUrl: SmokeTestConfig.audioUrl,
        audioFormat: SmokeTestConfig.audioFormat,
      ).run();

      if (!mounted) {
        return;
      }

      final draft = DraftEntry(
        text: result.transcript,
        profileName: 'Soniox',
        createdAt: DateTime.now(),
      );
      setState(() {
        _captureState = CaptureState.idle;
        _tabIndex = 0;
        _smokeTestStatus = SmokeTestStatus(
          label: 'Soniox smoke test passed',
          detail: result.partial
              ? 'Received realtime tokens after sending ${result.bytesSent} bytes.'
              : 'Sent ${result.bytesSent} bytes and received a finished result.',
          transcript: result.transcript,
          finished: true,
        );
        _drafts.insert(0, draft);
      });
      await _publishTextWithFeedback(
        draft.text,
        message: 'Smoke test transcript copied to clipboard.',
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _captureState = CaptureState.idle;
        _tabIndex = 0;
        _smokeTestStatus = SmokeTestStatus(
          label: 'Soniox smoke test failed',
          detail: error.toString(),
          failed: true,
          finished: true,
        );
      });
    }
  }

  Future<void> _runBailianSmokeTest() async {
    setState(() {
      _captureState = CaptureState.processing;
      _smokeTestStatus = const SmokeTestStatus(
        label: 'Real Bailian smoke test',
        detail:
            'Calling Bailian text, ASR, and realtime APIs from the iOS simulator.',
      );
    });

    try {
      final saved = await _providerSettingsStore.load();
      final result = await BailianSmokeTestRunner(
        apiBase: SmokeTestConfig.bailianApiBase,
        apiKey: saved.bailianApiKey,
        textModel: SmokeTestConfig.bailianOpenAiModel,
        asrModel: SmokeTestConfig.bailianAsrModel,
        asrAudioUrl: SmokeTestConfig.bailianAsrAudioUrl,
        realtimeUrl: SmokeTestConfig.bailianRealtimeUrl,
        realtimeModel: SmokeTestConfig.bailianRealtimeModel,
        realtimeAudioUrl: SmokeTestConfig.audioUrl,
      ).run();
      debugPrint(
        'SHINSOKU_BAILIAN_E2E_PASS ${result.steps.map((step) => '${step.name}: ${step.detail}').join(' | ')}',
      );

      if (!mounted) {
        return;
      }

      final draft = result.transcript.isNotEmpty
          ? DraftEntry(
              text: result.transcript,
              profileName: 'Bailian',
              createdAt: DateTime.now(),
            )
          : null;
      setState(() {
        _captureState = CaptureState.idle;
        _tabIndex = 0;
        _smokeTestStatus = SmokeTestStatus(
          label: 'Bailian smoke test passed',
          detail: result.steps
              .map((step) => '${step.name}: ${step.detail}')
              .join('\n'),
          transcript: result.transcript,
          finished: true,
        );
        if (draft != null) {
          _drafts.insert(0, draft);
        }
      });
      if (draft != null) {
        await _publishTextWithFeedback(
          draft.text,
          message: 'Smoke test transcript copied to clipboard.',
        );
      }
    } catch (error) {
      debugPrint('SHINSOKU_BAILIAN_E2E_FAIL $error');
      if (!mounted) {
        return;
      }

      setState(() {
        _captureState = CaptureState.idle;
        _tabIndex = 0;
        _smokeTestStatus = SmokeTestStatus(
          label: 'Bailian smoke test failed',
          detail: error.toString(),
          failed: true,
          finished: true,
        );
      });
    }
  }
  // i18n-ignore-end

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      RecordView(
        key: _recordKey,
        transcript: _live,
        externalEdit: _recordExternalEdit,
        onDoneText: _doneRecordText,
        profiles: _profiles,
        selectedProfileIndex: _selectedProfileIndex,
        captureState: _captureState,
        microphoneAllowed: _microphoneAllowed,
        smokeTestStatus: _smokeTestStatus,
        onProfileSelected: (index) {
          unawaited(_selectProfile(index));
        },
        onCapturePressed: _toggleCapture,
        onSaveText: _saveRecordText,
        onCopyText: _copyRecordText,
        onOpenMicrophoneSettings: _handleMicrophoneSettingsPressed,
        onOpenSettings: () => _selectTab(3),
        profileReason: activeProfileReason(
          context.l10n,
          _activeProfile.name,
          resolveActive(_activeProfileStore.selection, _profiles).source,
        ),
        // Only while there is something to recover (the slot keeps its
        // plain layout otherwise).
        recovered: _recovered.current == null
            ? null
            : RecoveredCard(
                recovered: _recovered,
                enabled: _captureState == CaptureState.idle,
              ),
      ),
      DraftsView(
        drafts: _drafts,
        onDelete: _deleteDraft,
        onEdit: _showDraftEditor,
        onCopy: (draft) => _publishTextWithFeedback(
          draft.publishText,
          message: context.l10n.draftsCopied,
        ),
      ),
      NearbyTab(
        profiles: [
          for (final profile in _profiles)
            NearbyProfileOption(
              id: switch (profile.id) {
                'dictation' => 'default',
                'zh_to_en' => 'zh-to-en',
                _ => profile.id,
              },
              label: profile.name,
            ),
        ],
      ),
      SettingsView(
        microphoneAllowed: _microphoneAllowed,
        keyboardExtensionEnabled: _keyboardExtensionEnabled,
        cloudProcessingEnabled: _cloudProcessingEnabled,
        providerSettings: _providerSettings,
        providerSettingsLoading: _providerSettingsLoading,
        onMicrophonePressed: _handleMicrophoneSettingsPressed,
        onKeyboardChanged: (value) {
          setState(() {
            _keyboardExtensionEnabled = value;
          });
        },
        onCloudProcessingChanged: (value) {
          setState(() {
            _cloudProcessingEnabled = value;
          });
        },
        onProviderSettingsChanged: _saveProviderSettings,
        profiles: _profiles,
        onProfileAdded: _addVoiceProfile,
        onProfileOpened: (profile) => _showVoiceProfileEditor(profile: profile),
        fieldRules: _fieldRules,
        onFieldRulesChanged: _saveFieldRules,
        onOpenShortcuts: openShortcutsApp,
        revealPostProcessing: _revealPostProcessing,
        revealRecognition: _revealRecognition,
        onPasteSetupLink: _pasteSetupLink,
        providerConfigs: _providerConfigs,
        onSwitchProviderConfig: _switchProviderConfig,
      ),
    ];

    return ShellScaffold(
      tabIndex: _tabIndex,
      secondaryIndex: _secondaryTab,
      onTabSelected: _selectTab,
      // Invariant D2: folding mid-capture lands on Record, with Stop.
      holdRecord: _captureState != CaptureState.idle,
      pages: pages,
    );
  }
}

/// provider-configs-01: the shell's live settings as the configurations see
/// them (last stored values; a raw store that throws on failure).
class _ShellLiveSettings implements LiveProviderSettings {
  _ShellLiveSettings(this._shell);

  final _MobileShellState _shell;

  @override
  ProviderSettings get stored =>
      _shell._storedProviderSettings ?? _shell._providerSettings;

  @override
  Future<void> save(ProviderSettings settings) async {
    await _shell._providerSettingsStore.save(settings);
    _shell._storedProviderSettings = settings;
  }
}
