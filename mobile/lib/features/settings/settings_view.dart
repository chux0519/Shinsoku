import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shinsoku_mobile/features/settings/chinese_output_row.dart';
import 'package:shinsoku_mobile/features/settings/field_rules_view.dart';
import 'package:shinsoku_mobile/features/settings/keyboard_setup_view.dart';
import 'package:shinsoku_mobile/features/settings/on_device_row.dart';
import 'package:shinsoku_mobile/features/settings/post_processing_section.dart';
import 'package:shinsoku_mobile/features/settings/provider_configs_page.dart';
import 'package:shinsoku_mobile/features/settings/record_in_keyboard_row.dart';
import 'package:shinsoku_mobile/features/settings/use_in_apps_view.dart';
import 'package:shinsoku_mobile/l10n/failure_text.dart';
import 'package:shinsoku_mobile/l10n/l10n.dart';
import 'package:shinsoku_mobile/services/field_rules.dart';
import 'package:shinsoku_mobile/services/on_device_speech.dart';
import 'package:shinsoku_mobile/services/polish_models.dart';
import 'package:shinsoku_mobile/services/pro_entitlement.dart';
import 'package:shinsoku_mobile/services/provider_configs.dart';
import 'package:shinsoku_mobile/services/provider_settings.dart';
import 'package:shinsoku_mobile/services/region_defaults.dart';
import 'package:shinsoku_mobile/services/transcription_service.dart';
import 'package:shinsoku_mobile/services/voice_profiles.dart';
import 'package:shinsoku_mobile/ui/ui.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({
    required this.microphoneAllowed,
    required this.keyboardExtensionEnabled,
    required this.cloudProcessingEnabled,
    required this.providerSettings,
    required this.providerSettingsLoading,
    required this.onMicrophonePressed,
    required this.onKeyboardChanged,
    required this.onCloudProcessingChanged,
    required this.onProviderSettingsChanged,
    this.profiles = const [],
    this.onProfileAdded,
    this.onProfileOpened,
    this.fieldRules = const FieldRules(),
    this.onFieldRulesChanged,
    this.onOpenShortcuts,
    this.recordInKeyboardPreview,
    this.onDevicePreview,
    this.polishModelCache,
    this.polishModelsLoader,
    this.polishFlaggedModel,
    this.revealPostProcessing,
    this.revealRecognition,
    this.onPasteSetupLink,
    this.providerConfigs,
    this.onSwitchProviderConfig,
    this.initialScrollOffset = 0,
    super.key,
  });

  final bool microphoneAllowed;
  final bool keyboardExtensionEnabled;
  final bool cloudProcessingEnabled;
  final ProviderSettings providerSettings;
  final bool providerSettingsLoading;
  final VoidCallback onMicrophonePressed;
  final ValueChanged<bool> onKeyboardChanged;
  final ValueChanged<bool> onCloudProcessingChanged;

  /// settings-autosave: stores the settings as edited. Called on every pick
  /// and, for text fields, [storeDelay] after typing stops (or right away on
  /// focus loss, leaving Settings, or the app going to the background).
  /// Throws when storing fails; the form keeps what was typed.
  final Future<void> Function(ProviderSettings settings)
  onProviderSettingsChanged;

  /// Voice profiles (DESIGN §7: Settings › Profiles).
  final List<VoiceProfile> profiles;
  final VoidCallback? onProfileAdded;
  final ValueChanged<VoiceProfile>? onProfileOpened;

  /// Field-kind rules and the Shortcuts launcher (profile-01 P4).
  final FieldRules fieldRules;
  final Future<void> Function(FieldRules rules)? onFieldRulesChanged;
  final Future<bool> Function()? onOpenShortcuts;

  /// Host renders / tests: show this value for "Record inside the keyboard"
  /// instead of loading it from the App Group.
  final bool? recordInKeyboardPreview;

  /// Host renders / tests: the "On this iPhone" state instead of asking iOS.
  final OnDeviceState? onDevicePreview;

  /// Host renders / tests: post-processing model list cache, loader, and the
  /// flagged (unavailable) model instead of the stored flag.
  final PolishModelCache? polishModelCache;
  final PolishModelsLoader? polishModelsLoader;
  final String? polishFlaggedModel;

  /// Each change scrolls the page to the post-processing card (deep link
  /// `settings/post-processing`).
  final ValueListenable<int>? revealPostProcessing;

  /// provider-import-01: bumped after a setup link was imported; scrolls to
  /// the recognition provider's card (key, model, server row).
  final ValueListenable<int>? revealRecognition;

  /// provider-import-01 r2: "Paste setup link" (reads the clipboard only on
  /// the tap). Null hides the row.
  final Future<void> Function()? onPasteSetupLink;

  /// provider-configs-01: the service configurations (first row of
  /// Recognition). Null hides the row.
  final ProviderConfigs? providerConfigs;

  /// Switches to a configuration (the shell stores, publishes and says so).
  final Future<void> Function(String id)? onSwitchProviderConfig;

  /// Where the page starts scrolled to (host review scenes).
  @visibleForTesting
  final double initialScrollOffset;

  /// How long after the last keystroke a text field is stored.
  static const storeDelay = Duration(seconds: 1);

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView>
    with WidgetsBindingObserver {
  late String _speechProvider;

  /// provider-import-01: not a text field (a setup link sets it); shown with
  /// Reset when it is not Soniox's own server.
  late String _sonioxRealtimeUrl;

  /// The cloud provider the segmented control shows (K8: kept while
  /// "On this iPhone" is on, restored when it is turned off).
  late String _cloudProvider;
  late String _bailianAsrMode;
  late bool _textTransformEnabled;

  /// zh-hant-01: `ProviderSettings.chineseOutput` ('' = As recognized).
  late String _chineseOutput;
  bool _showBailianKey = false;
  bool _showSonioxKey = false;

  late final TextEditingController _bailianBaseController;
  late final TextEditingController _bailianKeyController;
  final _polish = PolishForm();
  late final _scroll = ScrollController(
    initialScrollOffset: widget.initialScrollOffset,
  );
  final _polishKey = GlobalKey();
  final _providerKey = GlobalKey();
  late final TextEditingController _bailianAsrModelController;
  late final TextEditingController bailianRealtimeUrlController;
  late final TextEditingController bailianRealtimeModelController;
  late final TextEditingController _sonioxKeyController;
  late final TextEditingController _sonioxModelController;

  /// The text-field store waiting for typing to stop.
  Timer? _storeTimer;

  /// The settings last handed to the shell (or applied from it): incoming
  /// settings with the same values are our own and never re-applied.
  late ProviderSettings _lastSent;

  /// The form as last stored successfully (or applied); a store is needed
  /// when the form differs from it.
  late ProviderSettings _formAtLastStore;

  /// Settings' tab is showing (TickerMode); leaving it flushes.
  bool _visible = true;

  /// True while [_applySettings] fills the fields (not an edit).
  bool _applying = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    FocusManager.instance.addListener(_focusChanged);
    _bailianBaseController = TextEditingController();
    _bailianKeyController = TextEditingController();
    _polish.addListener(_refreshPostProcessingModelLabel);
    _polish.onPicked = _storeNow;
    widget.revealPostProcessing?.addListener(_reveal);
    widget.revealRecognition?.addListener(_revealProvider);
    if ((widget.revealPostProcessing?.value ?? 0) > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
    }
    _bailianAsrModelController = TextEditingController();
    bailianRealtimeUrlController = TextEditingController();
    bailianRealtimeModelController = TextEditingController();
    _sonioxKeyController = TextEditingController();
    _sonioxModelController = TextEditingController();
    _applySettings(widget.providerSettings);
    for (final c in _textControllers) {
      c.addListener(_textChanged);
    }
  }

  /// Every text field of the form (each stores after typing stops).
  List<TextEditingController> get _textControllers => [
    _bailianBaseController,
    _bailianKeyController,
    _bailianAsrModelController,
    bailianRealtimeUrlController,
    bailianRealtimeModelController,
    _sonioxKeyController,
    _sonioxModelController,
    _polish.base,
    _polish.key,
    _polish.model,
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (_visible && !visible) _flush();
    _visible = visible;
  }

  @override
  void didUpdateWidget(covariant SettingsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.providerSettings;
    if (identical(oldWidget.providerSettings, next)) return;
    // The form is the source of truth while Settings is open: what we just
    // stored coming back must not touch the fields (caret, typing).
    if (next.sameStoredValues(_lastSent)) return;
    // Someone else changed the settings (launch load, a profile turning
    // post-processing on): show them.
    _storeTimer?.cancel();
    _storeTimer = null;
    _applySettings(next);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _flush();
    }
  }

  @override
  void dispose() {
    _flush(showFailure: false);
    WidgetsBinding.instance.removeObserver(this);
    FocusManager.instance.removeListener(_focusChanged);
    _polish.onPicked = null;
    _polish.removeListener(_refreshPostProcessingModelLabel);
    widget.revealPostProcessing?.removeListener(_reveal);
    widget.revealRecognition?.removeListener(_revealProvider);
    _scroll.dispose();
    _polish.dispose();
    _bailianBaseController.dispose();
    _bailianKeyController.dispose();
    _bailianAsrModelController.dispose();
    bailianRealtimeUrlController.dispose();
    bailianRealtimeModelController.dispose();
    _sonioxKeyController.dispose();
    _sonioxModelController.dispose();
    super.dispose();
  }

  Future<void> _reveal() => _revealCard(_polishKey);

  Future<void> _revealProvider() => _revealCard(_providerKey);

  /// Scrolls until the (lazily built) card exists, then brings it to the top.
  Future<void> _revealCard(GlobalKey key) async {
    for (var i = 0; i < 30 && mounted; i++) {
      final target = key.currentContext;
      if (target != null && target.mounted) {
        await Scrollable.ensureVisible(target, alignment: 0.02);
        return;
      }
      if (_scroll.hasClients) {
        final p = _scroll.position;
        _scroll.jumpTo(
          (p.pixels + p.viewportDimension * 0.6).clamp(0, p.maxScrollExtent),
        );
      }
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  void _refreshPostProcessingModelLabel() {
    if (mounted) {
      setState(() {});
    }
  }

  void _applySettings(ProviderSettings settings) {
    _applying = true;
    _speechProvider = settings.speechProvider;
    _cloudProvider = settings.speechProvider == speechProviderOnDevice
        ? (settings.sonioxApiKey.trim().isNotEmpty
              ? speechProviderSoniox
              : speechProviderBailian)
        : settings.speechProvider;
    _bailianAsrMode =
        {
          bailianAsrModeRealtime,
          bailianAsrModeQwen,
        }.contains(settings.bailianAsrMode)
        ? settings.bailianAsrMode
        : bailianAsrModeRealtime;
    _textTransformEnabled = settings.textTransformEnabled;
    _chineseOutput = settings.chineseOutput;
    _bailianBaseController.text = settings.bailianApiBase;
    _bailianKeyController.text = settings.bailianApiKey;
    // polish-01: post-processing has its own card (migrated values).
    _polish.apply(settings);
    _bailianAsrModelController.text = settings.bailianAsrModel;
    bailianRealtimeUrlController.text = settings.bailianRealtimeUrl;
    bailianRealtimeModelController.text = settings.bailianRealtimeModel;
    _sonioxKeyController.text = settings.sonioxApiKey;
    _sonioxModelController.text = settings.sonioxModel;
    _sonioxRealtimeUrl = settings.sonioxRealtimeUrl;
    _applying = false;
    _lastSent = settings;
    _formAtLastStore = _formSettings();
  }

  /// A switch, segment or picker changed: [change] the form, store now.
  void _pick(VoidCallback change) {
    setState(change);
    _storeNow();
  }

  void _textChanged() {
    if (_applying) return;
    // Caret and selection moves notify too: only a changed value stores.
    if (_formSettings().sameStoredValues(_formAtLastStore)) {
      _storeTimer?.cancel();
      _storeTimer = null;
      return;
    }
    _storeTimer?.cancel();
    _storeTimer = Timer(SettingsView.storeDelay, _storeNow);
  }

  void _focusChanged() {
    if (_storeTimer != null) _flush();
  }

  /// Stores a pending text edit right away (focus loss, leaving Settings,
  /// background, dispose).
  void _flush({bool showFailure = true}) {
    if (_storeTimer == null &&
        _formSettings().sameStoredValues(_formAtLastStore)) {
      return;
    }
    _storeNow(showFailure: showFailure);
  }

  void _storeNow({bool showFailure = true}) {
    _storeTimer?.cancel();
    _storeTimer = null;
    final settings = _formSettings();
    if (settings.sameStoredValues(_formAtLastStore)) return;
    _lastSent = settings;
    unawaited(_store(settings, showFailure: showFailure));
  }

  Future<void> _store(
    ProviderSettings settings, {
    required bool showFailure,
  }) async {
    try {
      await widget.onProviderSettingsChanged(settings);
      _formAtLastStore = settings;
    } catch (error) {
      // The fields keep what was typed; the next change or flush retries.
      if (showFailure && mounted) _showSaveFailed(error);
    }
  }

  void _showSaveFailed(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.l10n.settingsSaveFailed(describeFailure(context.l10n, error)),
        ),
      ),
    );
  }

  /// The settings as the form shows them (trimmed like a store).
  ProviderSettings _formSettings() {
    return _polish.applyTo(
      ProviderSettings(
        speechProvider: _speechProvider,
        textTransformEnabled: _textTransformEnabled,
        bailianAsrMode: _bailianAsrMode,
        bailianApiBase: _bailianBaseController.text.trim(),
        bailianApiKey: _bailianKeyController.text.trim(),
        // Legacy field, kept as stored (the polish model below replaces it).
        bailianTextModel: widget.providerSettings.bailianTextModel,
        bailianAsrModel: _bailianAsrModelController.text.trim(),
        bailianRealtimeUrl: bailianRealtimeUrlController.text.trim(),
        bailianRealtimeModel: bailianRealtimeModelController.text.trim(),
        sonioxApiKey: _sonioxKeyController.text.trim(),
        sonioxModel: _sonioxModelController.text.trim(),
        sonioxRealtimeUrl: _sonioxRealtimeUrl,
        // Not edited here (I3): keep what first launch or the user stored.
        sonioxLanguageHints: widget.providerSettings.sonioxLanguageHints,
        bailianLanguageHint: widget.providerSettings.bailianLanguageHint,
        chineseOutput: _chineseOutput,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final providerConfigured = switch (_speechProvider) {
      'soniox' => _sonioxKeyController.text.trim().isNotEmpty,
      _ => _bailianKeyController.text.trim().isNotEmpty,
    };
    final textModel = _polish.model.text.trim().isEmpty
        ? polishPresetLabel(l, _polish.presetInfo)
        : _polish.model.text.trim();
    const gap = SizedBox(height: SkSpace.xl);
    const fieldGap = SizedBox(height: SkSpace.m);

    return SkPage(
      controller: _scroll,
      title: l.settingsTitle,
      children: [
        // pricing-01: first, so Restore Purchases is easy to find.
        _ProSection(),
        gap,
        SkSection(
          label: l.settingsSectionRecognition,
          children: [
            if (widget.providerConfigs case final configs?)
              _ServiceConfigRow(
                configs: configs,
                onSwitch: widget.onSwitchProviderConfig ?? (_) async {},
              ),
            SkListRow.toggle(
              leading: Icons.mic_none_rounded,
              title: l.settingsMicrophoneTitle,
              subtitle: widget.microphoneAllowed
                  ? l.settingsMicrophoneAllowed
                  : l.settingsMicrophoneTapToAllow,
              value: widget.microphoneAllowed,
              onChanged: (_) => widget.onMicrophonePressed(),
            ),
            SkSectionBody(
              child: SkSegmented<String>(
                semanticLabel: l.settingsSpeechProvider,
                segments: const [
                  SkSegment(value: 'bailian', label: 'Bailian'),
                  SkSegment(value: 'soniox', label: 'Soniox'),
                ],
                selected: _cloudProvider,
                onChanged: (value) => _pick(() {
                  _cloudProvider = value;
                  _speechProvider = value;
                }),
              ),
            ),
            OnDeviceRow(
              selected: _speechProvider == speechProviderOnDevice,
              onChanged: (on) => _pick(
                () => _speechProvider = on
                    ? speechProviderOnDevice
                    : _cloudProvider,
              ),
              localeId: onDeviceLocaleId(
                widget.providerSettings.copyWith(
                  speechProvider: _speechProvider,
                  chineseOutput: _chineseOutput,
                ),
                deviceLocaleIds(),
              ),
              polishKeyPresent: _polish
                  .target(_bailianKeyController.text)
                  .apiKey
                  .isNotEmpty,
              preview: widget.onDevicePreview,
            ),
            ChineseOutputRow(
              value: _chineseOutput,
              onChanged: (value) => _pick(() => _chineseOutput = value),
            ),
            SkListRow.toggle(
              leading: Icons.translate_rounded,
              title: l.settingsPostProcessingTitle,
              subtitle: l.settingsPostProcessingSubtitle(textModel),
              value: _textTransformEnabled,
              onChanged: (value) => _pick(() => _textTransformEnabled = value),
            ),
            SkListRow.toggle(
              leading: Icons.cloud_outlined,
              title: l.settingsCloudTitle,
              subtitle: providerConfigured
                  ? l.settingsCloudSaved
                  : l.settingsCloudNotSaved,
              value: widget.cloudProcessingEnabled,
              onChanged: widget.onCloudProcessingChanged,
            ),
            if (widget.onPasteSetupLink case final paste?)
              // Scenes find the row here (M17).
              Semantics(
                identifier: 'settings.paste-setup',
                child: SkListRow(
                  key: const ValueKey('settings-paste-setup'),
                  leading: Icons.content_paste_rounded,
                  title: l.settingsPasteSetupLink,
                  subtitle: l.settingsPasteSetupLinkSubtitle,
                  accentTitle: true,
                  onTap: paste,
                ),
              ),
          ],
        ),
        gap,
        if (widget.providerSettingsLoading) ...[
          SkStatusLine(text: l.settingsLoading, busy: true),
          const SizedBox(height: SkSpace.m),
        ],
        SkSection(
          key: _providerKey,
          label: _speechProvider == 'soniox' ? 'Soniox' : 'Bailian',
          children: [
            SkSectionBody(
              child: _speechProvider == 'soniox'
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _keyField(
                          _sonioxKeyController,
                          show: _showSonioxKey,
                          onToggle: () =>
                              setState(() => _showSonioxKey = !_showSonioxKey),
                        ),
                        fieldGap,
                        SkTextArea.field(
                          controller: _sonioxModelController,
                          label: l.settingsRealtimeModel,
                        ),
                        ..._serverRow(
                          url: _sonioxRealtimeUrl,
                          defaultUrl: defaultSonioxRealtimeUrl,
                          onReset: () => _pick(
                            () => _sonioxRealtimeUrl = defaultSonioxRealtimeUrl,
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _keyField(
                          _bailianKeyController,
                          show: _showBailianKey,
                          onToggle: () => setState(
                            () => _showBailianKey = !_showBailianKey,
                          ),
                        ),
                        ..._serverRow(
                          url: bailianRealtimeUrlController.text,
                          defaultUrl: defaultBailianRealtimeUrl,
                          onReset: () => _pick(
                            () => bailianRealtimeUrlController.text =
                                defaultBailianRealtimeUrl,
                          ),
                        ),
                        fieldGap,
                        _FieldLabel(l.settingsRecognitionMode),
                        SkSegmented<String>(
                          semanticLabel: l.settingsRecognitionMode,
                          segments: [
                            SkSegment(
                              value: bailianAsrModeRealtime,
                              label: l.settingsModeStreaming,
                            ),
                            SkSegment(
                              value: bailianAsrModeQwen,
                              label: 'Qwen-ASR',
                            ),
                          ],
                          selected: _bailianAsrMode,
                          onChanged: (value) =>
                              _pick(() => _bailianAsrMode = value),
                        ),
                        fieldGap,
                        SkTextArea.field(
                          controller: bailianRealtimeModelController,
                          label: l.settingsStreamingModel,
                        ),
                        fieldGap,
                        SkTextArea.field(
                          controller: _bailianAsrModelController,
                          label: l.settingsBatchModel,
                        ),
                        fieldGap,
                        SkTextArea.field(
                          controller: _bailianBaseController,
                          label: l.settingsBaseUrl,
                          keyboardType: TextInputType.url,
                        ),
                        fieldGap,
                        SkTextArea.field(
                          controller: bailianRealtimeUrlController,
                          label: l.settingsRealtimeUrl,
                          keyboardType: TextInputType.url,
                        ),
                      ],
                    ),
            ),
          ],
        ),
        gap,
        PostProcessingSection(
          key: _polishKey,
          form: _polish,
          recognitionKey: () => _bailianKeyController.text,
          cache: widget.polishModelCache,
          loadModels: widget.polishModelsLoader,
          flaggedModel: widget.polishFlaggedModel,
        ),
        gap,
        SettingsProfilesSection(
          profiles: widget.profiles,
          onProfileAdded: widget.onProfileAdded,
          onProfileOpened: widget.onProfileOpened,
          fieldRules: widget.fieldRules,
          onFieldRulesChanged: widget.onFieldRulesChanged,
          onOpenShortcuts: widget.onOpenShortcuts,
        ),
        gap,
        SettingsKeyboardSection(
          recordInKeyboardPreview: widget.recordInKeyboardPreview,
        ),
      ],
    );
  }

  /// provider-import-01: the recognition server's host, only when it is not
  /// the provider's own, with "Reset to default".
  List<Widget> _serverRow({
    required String url,
    required String defaultUrl,
    required VoidCallback onReset,
  }) {
    final trimmed = url.trim();
    if (trimmed.isEmpty || trimmed == defaultUrl) return const [];
    final l = context.l10n;
    final c = SkColors.of(context);
    final host = Uri.tryParse(trimmed)?.host ?? '';
    return [
      const SizedBox(height: SkSpace.m),
      Row(
        key: const ValueKey('settings-server-row'),
        children: [
          Expanded(
            // Scenes find the host here (M17).
            child: Semantics(
              container: true,
              identifier: 'settings.server',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _FieldLabel(l.settingsServer),
                  Text(
                    host.isEmpty ? trimmed : host,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SkType.body.copyWith(color: c.text),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: SkSpace.m),
          Semantics(
            identifier: 'settings.server-reset',
            child: SkButton.text(
              key: const ValueKey('settings-server-reset'),
              label: l.settingsServerReset,
              onPressed: onReset,
            ),
          ),
        ],
      ),
    ];
  }

  Widget _keyField(
    TextEditingController controller, {
    required bool show,
    required VoidCallback onToggle,
  }) {
    return SkTextArea.field(
      controller: controller,
      label: context.l10n.settingsApiKey,
      obscureText: !show,
      trailing: SkIconButton(
        tooltip: show
            ? context.l10n.settingsHideKey
            : context.l10n.settingsShowKey,
        onPressed: onToggle,
        icon: show ? Icons.visibility_off_outlined : Icons.visibility_outlined,
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: SkType.secondary.copyWith(
          color: SkColors.of(context).textSecondary,
        ),
      ),
    );
  }
}

/// Settings › Shinsoku Pro (pricing-01): status, buy (opens the sheet),
/// Restore Purchases.
class _ProSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final entitlement = ProScope.of(context);
    final state = entitlement.value;
    return SkSection(
      children: [
        SkListRow(
          key: const ValueKey('settings-pro'),
          leading: Icons.workspace_premium_outlined,
          title: l.proName,
          subtitle: l.proSettingsSubtitle,
          // A short trailing label: the row's value column would squeeze
          // the subtitle for a price this short.
          trailing: switch (state.owned
              ? l.proStatusUnlocked
              : state.productPrice) {
            final String text => Text(
              text,
              style: SkType.body.copyWith(
                color: SkColors.of(context).textSecondary,
              ),
            ),
            null => null,
          },
          chevron: true,
          onTap: () => showProSheet(context),
        ),
        if (!state.owned)
          SkListRow(
            key: const ValueKey('settings-pro-restore'),
            leading: Icons.restore_rounded,
            title: l.proRestore,
            accentTitle: true,
            onTap: state.busy
                ? null
                : () async {
                    await entitlement.restore();
                    if (context.mounted && entitlement.value.notice != null) {
                      await showProSheet(context);
                    }
                  },
          ),
      ],
    );
  }
}

/// Settings › Profiles: the profiles, Add profile (Pro), Use in apps and Field
/// rules. Also rendered on its own for the store screenshots ([label] empty
/// when a page title already says Profiles).
class SettingsProfilesSection extends StatelessWidget {
  const SettingsProfilesSection({
    required this.profiles,
    this.onProfileAdded,
    this.onProfileOpened,
    this.fieldRules = const FieldRules(),
    this.onFieldRulesChanged,
    this.onOpenShortcuts,
    this.label,
    super.key,
  });

  final List<VoiceProfile> profiles;
  final VoidCallback? onProfileAdded;
  final ValueChanged<VoiceProfile>? onProfileOpened;
  final FieldRules fieldRules;
  final Future<void> Function(FieldRules rules)? onFieldRulesChanged;
  final Future<bool> Function()? onOpenShortcuts;

  /// Section label; null = "Profiles", '' = none.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final owned = ProScope.ownedOf(context);
    return SkSection(
      label: label == '' ? null : (label ?? l.settingsSectionProfiles),
      children: [
        for (final profile in profiles)
          SkListRow(
            title: profile.name,
            subtitle: profileListDescription(l, profile),
            subtitleMaxLines: 1,
            chevron: true,
            onTap: onProfileOpened == null
                ? null
                : () => onProfileOpened!(profile),
          ),
        // Creating a profile needs Pro (pricing-01); without it the row
        // opens the Pro sheet.
        SkListRow(
          key: const ValueKey('settings-add-profile'),
          leading: Icons.add_rounded,
          title: l.settingsAddProfile,
          accentTitle: true,
          trailing: owned ? null : const SkProBadge(),
          onTap: owned ? onProfileAdded : () => showProSheet(context),
        ),
        SkListRow(
          leading: Icons.apps_rounded,
          title: l.settingsUseInApps,
          subtitle: l.settingsUseInAppsSubtitle,
          trailing: owned ? null : const SkProBadge(),
          chevron: true,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => onOpenShortcuts == null
                  ? UseInAppsView.withSystemVersion()
                  : UseInAppsView.withSystemVersion(
                      onOpenShortcuts: onOpenShortcuts!,
                    ),
            ),
          ),
        ),
        SkListRow(
          leading: Icons.text_fields_rounded,
          title: l.settingsFieldRules,
          subtitle: l.settingsFieldRulesSubtitle,
          trailing: owned ? null : const SkProBadge(),
          chevron: true,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => FieldRulesView(
                profiles: profiles,
                rules: fieldRules,
                onChanged: onFieldRulesChanged ?? (_) async {},
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Settings › Keyboard: the setup guide and "Record inside the keyboard"
/// (kb-inline-01 K5a).
class SettingsKeyboardSection extends StatelessWidget {
  const SettingsKeyboardSection({this.recordInKeyboardPreview, super.key});

  /// See [SettingsView.recordInKeyboardPreview].
  final bool? recordInKeyboardPreview;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SkSection(
      label: l.settingsSectionKeyboard,
      children: [
        SkListRow(
          leading: Icons.keyboard_alt_outlined,
          title: l.settingsKeyboardSetup,
          subtitle: l.settingsKeyboardSetupSubtitle,
          chevron: true,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => const KeyboardSetupView(),
            ),
          ),
        ),
        RecordInKeyboardRow(initialValue: recordInKeyboardPreview),
      ],
    );
  }
}

/// provider-configs-01: Settings › Recognition, first row: the configuration
/// in use; opens the list.
class _ServiceConfigRow extends StatelessWidget {
  const _ServiceConfigRow({required this.configs, required this.onSwitch});

  final ProviderConfigs configs;
  final Future<void> Function(String id) onSwitch;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return ListenableBuilder(
      listenable: configs,
      builder: (context, _) {
        final list = configs.list;
        // Scenes find the row here (M17).
        return Semantics(
          identifier: 'settings.configs',
          child: SkListRow(
            key: const ValueKey('settings-configs'),
            leading: Icons.layers_outlined,
            title: l.settingsServiceConfig,
            value: list == null ? null : providerConfigName(l, list.active),
            chevron: true,
            onTap: list == null
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (context) => ProviderConfigsPage(
                        configs: configs,
                        onSwitch: onSwitch,
                      ),
                    ),
                  ),
          ),
        );
      },
    );
  }
}
