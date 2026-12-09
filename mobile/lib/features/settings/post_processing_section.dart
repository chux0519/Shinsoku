// polish-01 P2: Settings › Post-processing, its own card (not under Bailian):
// provider preset, base URL with warnings, key ("same as recognition" for
// Bailian), model with a Browse sheet, and Test.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shinsoku_mobile/l10n/failure_text.dart';
import 'package:shinsoku_mobile/l10n/l10n.dart';
import 'package:shinsoku_mobile/services/polish_models.dart';
import 'package:shinsoku_mobile/services/polish_provider.dart';
import 'package:shinsoku_mobile/services/provider_settings.dart';
import 'package:shinsoku_mobile/ui/ui.dart';

/// The post-processing fields being edited (stored with the rest of Settings:
/// picks right away, typing after it stops; settings-autosave).
class PolishForm extends ChangeNotifier {
  PolishForm() {
    for (final c in [base, key, model]) {
      c.addListener(notifyListeners);
    }
  }

  String _preset = polishPresetBailianCn;
  bool _sameKey = true;
  final base = TextEditingController();
  final key = TextEditingController();
  final model = TextEditingController();

  /// A pick (preset, "same key", a model from Browse): Settings stores now.
  VoidCallback? onPicked;

  String get preset => _preset;
  PolishPreset get presetInfo => polishPresetFor(_preset);

  /// "Same key as recognition" (Bailian presets only).
  bool get sameKey => presetInfo.usesBailianKey && _sameKey;
  set sameKey(bool value) {
    _sameKey = value;
    notifyListeners();
    onPicked?.call();
  }

  void apply(ProviderSettings s) {
    _preset = s.effectivePolishPreset;
    _sameKey = s.polishApiKey.trim().isEmpty;
    base.text = s.effectivePolishBase;
    key.text = s.polishApiKey;
    model.text = s.effectivePolishModel;
    notifyListeners();
  }

  /// A preset sets base and default model (Custom keeps what is typed). An own
  /// key is never carried to another provider.
  void choosePreset(String id) {
    if (id == _preset) return;
    final next = polishPresetFor(id);
    _preset = next.id;
    if (next.id != polishPresetCustom) {
      base.text = next.base;
      model.text = next.defaultModel;
    }
    key.clear();
    _sameKey = true;
    notifyListeners();
    onPicked?.call();
  }

  /// A model chosen in Browse (a pick, not typing).
  void pickModel(String id) {
    model.text = id.trim();
    onPicked?.call();
  }

  /// [s] with the edited post-processing fields.
  ProviderSettings applyTo(ProviderSettings s) => s.copyWith(
    polishPreset: _preset,
    polishApiBase: normalizePolishBase(base.text),
    polishApiKey: sameKey ? '' : key.text.trim(),
    polishModel: model.text.trim(),
  );

  /// What a request would use now; [recognitionKey] is the Bailian key field.
  PolishTarget target(String recognitionKey) => PolishTarget(
    preset: _preset,
    base: normalizePolishBase(base.text),
    apiKey: sameKey
        ? recognitionKey.trim()
        : (key.text.trim().isEmpty && presetInfo.usesBailianKey
              ? recognitionKey.trim()
              : key.text.trim()),
    model: model.text.trim(),
  );

  @override
  void dispose() {
    base.dispose();
    key.dispose();
    model.dispose();
    super.dispose();
  }
}

String polishPresetLabel(AppLocalizations l, PolishPreset p) =>
    p.id == polishPresetCustom ? l.settingsPolishProviderCustom : p.label;

/// Loads models (tests and renders pass a fake).
typedef PolishModelsLoader =
    Future<List<PolishModelInfo>> Function(PolishTarget);

class PostProcessingSection extends StatefulWidget {
  const PostProcessingSection({
    required this.form,
    required this.recognitionKey,
    this.cache,
    this.loadModels,
    this.httpClient,
    this.flaggedModel,
    super.key,
  });

  final PolishForm form;

  /// The Bailian key as typed in the Recognition card.
  final String Function() recognitionKey;
  final PolishModelCache? cache;
  final PolishModelsLoader? loadModels;

  /// For Test (tests inject a mock).
  final http.Client Function()? httpClient;

  /// The model a recent dictation found unavailable; null = read the stored
  /// flag.
  final String? flaggedModel;

  @override
  State<PostProcessingSection> createState() => _PostProcessingSectionState();
}

class _PostProcessingSectionState extends State<PostProcessingSection>
    with WidgetsBindingObserver {
  bool _showKey = false;
  PolishModelList? _list;
  String? _listKey;
  String _flagged = '';
  bool _testing = false;
  ({bool ok, String text, String? detail})? _testResult;

  PolishForm get form => widget.form;
  PolishModelCache get cache => widget.cache ?? PolishModelCache.instance;

  @override
  void initState() {
    super.initState();
    form.addListener(_changed);
    _flagged = widget.flaggedModel ?? '';
    if (widget.flaggedModel == null) {
      WidgetsBinding.instance.addObserver(this);
      _readFlag();
    }
    unawaited(_loadCached());
  }

  /// The keyboard writes the flag while the app is in the background: read it
  /// again whenever the app comes back.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _readFlag();
  }

  void _readFlag() {
    unawaited(
      ProviderSettingsStore()
          .readModelUnavailable()
          .then((m) {
            if (mounted) setState(() => _flagged = m);
          })
          .catchError((Object _) {}),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    form.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    final key = PolishModelCache.keyFor(form.preset, form.base.text);
    if (key != _listKey) unawaited(_loadCached());
    setState(() => _testResult = null);
  }

  Future<void> _loadCached() async {
    final key = PolishModelCache.keyFor(form.preset, form.base.text);
    _listKey = key;
    final list = await cache.read(form.preset, form.base.text);
    if (mounted && _listKey == key) setState(() => _list = list);
  }

  Future<List<PolishModelInfo>> _fetch(PolishTarget target) =>
      (widget.loadModels ??
      (t) => fetchPolishModels(t, httpClient: widget.httpClient))(target);

  Future<void> _browse() async {
    final target = form.target(widget.recognitionKey());
    final chosen = await showSkSheet<String>(
      context: context,
      builder: (context) => PolishModelSheet(
        target: target,
        cached: _list,
        current: form.model.text.trim(),
        load: _fetch,
        onLoaded: (list) {
          unawaited(cache.write(target.preset, target.base, list));
          if (mounted) setState(() => _list = list);
        },
      ),
    );
    if (chosen != null && chosen.trim().isNotEmpty) {
      form.pickModel(chosen);
    }
  }

  Future<void> _test() async {
    final l = context.l10n;
    final target = form.target(widget.recognitionKey());
    setState(() {
      _testing = true;
      _testResult = null;
    });
    final client = (widget.httpClient ?? http.Client.new)();
    ({bool ok, String text, String? detail}) result;
    try {
      await runPolish(
        target,
        intent: 'Reply with the user text unchanged.',
        transcript: 'OK',
        post: (url, headers, body) async {
          final r = await client
              .post(url, headers: headers, body: body)
              .timeout(const Duration(seconds: 15));
          Object? decoded;
          try {
            decoded = jsonDecode(utf8.decode(r.bodyBytes));
          } on FormatException {
            decoded = null;
          }
          return (r.statusCode, decoded);
        },
      );
      result = (
        ok: true,
        text: l.settingsPolishTestOk(target.model),
        detail: null,
      );
    } catch (error) {
      if (!mounted) return;
      result = (
        ok: false,
        text: l.settingsPolishTestFailed,
        detail: describeFailure(l, error),
      );
    } finally {
      client.close();
    }
    if (!mounted) return;
    setState(() {
      _testing = false;
      _testResult = result;
    });
  }

  Future<void> _pickPreset() async {
    final l = context.l10n;
    final picked = await showSkSheet<String>(
      context: context,
      builder: (context) => SkSheet(
        title: l.settingsPolishProviderSheetTitle,
        child: SkCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final p in polishPresets)
                SkListRow(
                  key: ValueKey('polish-preset-${p.id}'),
                  title: polishPresetLabel(l, p),
                  selected: p.id == form.preset,
                  onTap: () => Navigator.of(context).pop(p.id),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) form.choosePreset(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = SkColors.of(context);
    final preset = form.presetInfo;
    final issues = polishBaseIssues(form.base.text);
    final model = form.model.text.trim();
    final host = Uri.tryParse(normalizePolishBase(form.base.text))?.host ?? '';
    final warnings = <String>[
      if (issues.contains(PolishBaseIssue.invalid)) l.settingsPolishBaseInvalid,
      if (issues.contains(PolishBaseIssue.insecure))
        l.settingsPolishBaseInsecure,
      if (issues.contains(PolishBaseIssue.noVersion) &&
          !issues.contains(PolishBaseIssue.invalid))
        l.settingsPolishBaseNoVersion,
    ];
    final modelWarning = model.isEmpty
        ? null
        : (_flagged.isNotEmpty && _flagged == model)
        ? l.settingsPolishModelFlagged(model)
        : (_list != null && _list!.models.isNotEmpty && !_list!.contains(model))
        ? l.settingsPolishModelMissing(model)
        : null;
    const fieldGap = SizedBox(height: SkSpace.m);

    Widget note(String text, {bool warning = true}) => Padding(
      padding: const EdgeInsets.only(top: SkSpace.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            warning ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
            size: 18,
            color: warning ? c.tone(SkTone.warning) : c.textSecondary,
          ),
          const SizedBox(width: SkSpace.s),
          Expanded(
            child: Text(
              text,
              style: SkType.secondary.copyWith(color: c.textSecondary),
            ),
          ),
        ],
      ),
    );

    return SkSection(
      label: l.settingsSectionPostProcessing,
      children: [
        SkListRow(
          key: const ValueKey('polish-provider'),
          leading: Icons.hub_outlined,
          title: l.settingsPolishProvider,
          subtitle: polishPresetLabel(l, preset),
          chevron: true,
          onTap: _pickPreset,
        ),
        if (preset.usesBailianKey)
          SkListRow.toggle(
            key: const ValueKey('polish-same-key'),
            leading: Icons.key_outlined,
            title: l.settingsPolishSameKey,
            subtitle: l.settingsPolishSameKeySubtitle,
            value: form.sameKey,
            onChanged: (v) => form.sameKey = v,
          ),
        SkSectionBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SkTextArea.field(
                key: const ValueKey('polish-base'),
                controller: form.base,
                label: l.settingsBaseUrl,
                keyboardType: TextInputType.url,
              ),
              for (final w in warnings) note(w),
              if (issues.contains(PolishBaseIssue.localNetwork))
                note(l.settingsPolishBaseLocal, warning: false),
              if (preset.id == polishPresetCustom && host.isNotEmpty)
                note(l.settingsPolishCustomHost(host), warning: false),
              if (!form.sameKey) ...[
                fieldGap,
                SkTextArea.field(
                  key: const ValueKey('polish-key'),
                  controller: form.key,
                  label: l.settingsApiKey,
                  obscureText: !_showKey,
                  trailing: SkIconButton(
                    tooltip: _showKey ? l.settingsHideKey : l.settingsShowKey,
                    onPressed: () => setState(() => _showKey = !_showKey),
                    icon: _showKey
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ],
              fieldGap,
              SkTextArea.field(
                key: const ValueKey('polish-model'),
                controller: form.model,
                label: l.settingsPolishModel,
                trailing: SkIconButton(
                  key: const ValueKey('polish-browse-icon'),
                  tooltip: l.settingsPolishBrowse,
                  icon: Icons.list_rounded,
                  onPressed: _browse,
                ),
              ),
              if (modelWarning != null) note(modelWarning),
              fieldGap,
              Wrap(
                spacing: SkSpace.m,
                runSpacing: SkSpace.s,
                children: [
                  SkButton.secondary(
                    key: const ValueKey('polish-browse'),
                    label: l.settingsPolishBrowse,
                    icon: Icons.list_rounded,
                    onPressed: _browse,
                  ),
                  SkButton.secondary(
                    key: const ValueKey('polish-test'),
                    label: l.settingsPolishTest,
                    icon: Icons.play_arrow_rounded,
                    busy: _testing,
                    onPressed: model.isEmpty ? null : _test,
                  ),
                ],
              ),
              if (_testing || _testResult != null) ...[
                fieldGap,
                _testing
                    ? SkStatusLine(text: l.settingsPolishTesting, busy: true)
                    : SkStatusLine(
                        key: const ValueKey('polish-test-result'),
                        text: _testResult!.text,
                        detail: _testResult!.detail,
                        icon: _testResult!.ok
                            ? Icons.check_circle_outline_rounded
                            : Icons.error_outline_rounded,
                        tone: _testResult!.ok ? SkTone.success : SkTone.danger,
                      ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// The model browser: search (doubles as manual entry), the provider's list
/// filtered to chat models (toggle to show all), refresh. Pops the chosen id.
class PolishModelSheet extends StatefulWidget {
  const PolishModelSheet({
    required this.target,
    required this.load,
    this.cached,
    this.current = '',
    this.initialQuery = '',
    this.onLoaded,
    this.maxAge = const Duration(hours: 24),
    super.key,
  });

  final PolishTarget target;
  final PolishModelsLoader load;
  final PolishModelList? cached;
  final String current;

  /// Search text to start with (renders).
  final String initialQuery;
  final ValueChanged<PolishModelList>? onLoaded;

  /// A cached list older than this is refreshed when the sheet opens.
  final Duration maxAge;

  @override
  State<PolishModelSheet> createState() => _PolishModelSheetState();
}

class _PolishModelSheetState extends State<PolishModelSheet> {
  final _search = TextEditingController();
  PolishModelList? _list;
  bool _loading = false;
  bool _showAll = false;
  PolishModelsFailureKind? _error;

  @override
  void initState() {
    super.initState();
    _list = widget.cached;
    _search.text = widget.initialQuery;
    _search.addListener(() => setState(() {}));
    final cached = widget.cached;
    if (cached == null ||
        DateTime.now().difference(cached.fetchedAt) > widget.maxAge) {
      unawaited(_refresh());
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final models = await widget.load(widget.target);
      final list = PolishModelList(models, DateTime.now());
      widget.onLoaded?.call(list);
      if (mounted) setState(() => _list = list);
    } on PolishModelsFailure catch (e) {
      debugPrint('Model list failed: ${e.kind}');
      if (mounted) setState(() => _error = e.kind);
    } catch (e) {
      debugPrint('Model list failed: $e');
      if (mounted) setState(() => _error = PolishModelsFailureKind.other);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _errorText(AppLocalizations l, PolishModelsFailureKind kind) =>
      switch (kind) {
        PolishModelsFailureKind.keyRejected => l.polishModelsErrKey,
        PolishModelsFailureKind.noList => l.polishModelsErrNoList,
        PolishModelsFailureKind.timeout => l.polishModelsErrTimeout,
        PolishModelsFailureKind.network => l.polishModelsErrNetwork,
        PolishModelsFailureKind.other => l.polishModelsErrOther,
      };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = SkColors.of(context);
    final query = _search.text.trim();
    final all = _list?.models ?? const <PolishModelInfo>[];
    final chat = all.where((m) => isLikelyChatModel(m.id)).toList();
    final hidden = all.length - chat.length;
    final source = _showAll ? all : chat;
    final lower = query.toLowerCase();
    final shown = lower.isEmpty
        ? source
        : source.where((m) => m.id.toLowerCase().contains(lower)).toList();
    final exact = all.any((m) => m.id == query);

    return SkSheet(
      title: l.polishModelsTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SkTextArea.field(
            key: const ValueKey('polish-models-search'),
            controller: _search,
            placeholder: l.polishModelsSearch,
            onSubmitted: (v) {
              if (v.trim().isNotEmpty) Navigator.of(context).pop(v.trim());
            },
            trailing: SkIconButton(
              key: const ValueKey('polish-models-refresh'),
              tooltip: l.polishModelsRefresh,
              icon: Icons.refresh_rounded,
              onPressed: _loading ? null : _refresh,
            ),
          ),
          const SizedBox(height: SkSpace.m),
          if (_loading)
            SkStatusLine(text: l.polishModelsLoading, busy: true)
          else if (_error != null)
            SkStatusLine(
              key: const ValueKey('polish-models-error'),
              text: _errorText(l, _error!),
              icon: Icons.error_outline_rounded,
              tone: SkTone.warning,
              actionLabel: l.polishModelsRefresh,
              onAction: _refresh,
            )
          else if (_list != null)
            Text(
              l.polishModelsListFrom(_list!.fetchedAt),
              style: SkType.caption.copyWith(color: c.textSecondary),
            ),
          const SizedBox(height: SkSpace.m),
          SkCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (query.isNotEmpty && !exact)
                  SkListRow(
                    key: const ValueKey('polish-models-use-typed'),
                    leading: Icons.edit_outlined,
                    title: l.polishModelsUse(query),
                    accentTitle: true,
                    onTap: () => Navigator.of(context).pop(query),
                  ),
                if (hidden > 0)
                  SkListRow.toggle(
                    key: const ValueKey('polish-models-show-all'),
                    title: l.polishModelsShowAll,
                    subtitle: l.polishModelsShowAllSubtitle(hidden),
                    value: _showAll,
                    onChanged: (v) => setState(() => _showAll = v),
                  ),
                for (final m in shown.take(300))
                  SkListRow(
                    key: ValueKey('polish-model-${m.id}'),
                    title: m.id,
                    selected: m.id == widget.current,
                    subtitle: [
                      if (m.reasoning) l.polishModelsReasoning,
                      if (m.contextLength != null && m.contextLength! >= 1000)
                        l.polishModelsContext(m.contextLength! ~/ 1000),
                    ].join(' · ').ifEmpty(null),
                    onTap: () => Navigator.of(context).pop(m.id),
                  ),
                if (_list != null && shown.isEmpty && !_loading)
                  SkSectionBody(
                    child: Text(
                      l.polishModelsEmpty,
                      style: SkType.secondary.copyWith(color: c.textSecondary),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

extension on String {
  String? ifEmpty(String? fallback) => isEmpty ? fallback : this;
}
