import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:shinsoku_mobile/l10n/l10n.dart';
import 'package:shinsoku_mobile/services/provider_configs.dart';
import 'package:shinsoku_mobile/services/region_defaults.dart';
import 'package:shinsoku_mobile/ui/ui.dart';

/// provider-configs-01: a configuration's name as shown (the migrated entry
/// has none: "My configuration" in the UI's language, C4).
String providerConfigName(AppLocalizations l, ProviderConfig config) =>
    config.name.isEmpty ? l.providerConfigDefaultName : config.name;

/// A recognition provider as drafts and the configurations list name it.
String recognitionProviderLabel(AppLocalizations l, String provider) =>
    switch (provider) {
      // i18n-ignore-start: brand names
      speechProviderSoniox => 'Soniox',
      speechProviderBailian => 'Bailian',
      // i18n-ignore-end
      speechProviderOnDevice => l.settingsOnDeviceTitle,
      _ => provider,
    };

/// Settings › Recognition › Service configuration: the list, a check on the
/// one in use, the host under linked ones. Tap switches ([onSwitch], C2);
/// each row's options rename or delete (never the one in use). Keys are
/// never shown.
class ProviderConfigsPage extends StatelessWidget {
  const ProviderConfigsPage({
    required this.configs,
    required this.onSwitch,
    super.key,
  });

  final ProviderConfigs configs;

  /// The shell's switch (stores, publishes, says what happened).
  final Future<void> Function(String id) onSwitch;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = SkColors.of(context);
    return Scaffold(
      appBar: SkTopBar(
        title: l.providerConfigsTitle,
        leading: SkIconButton(
          icon: Icons.arrow_back_ios_new_rounded,
          tooltip: l.commonBack,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: ListenableBuilder(
        listenable: configs,
        builder: (context, _) {
          final list = configs.list;
          return LayoutBuilder(
            builder: (context, constraints) {
              final insets = skPageInsets(context, constraints.maxWidth);
              return ListView(
                padding: insets.copyWith(
                  top: SkSpace.s,
                  bottom: MediaQuery.paddingOf(context).bottom + SkSpace.xl,
                ),
                children: [
                  Text(
                    l.providerConfigsIntro,
                    style: SkType.body.copyWith(color: c.textSecondary),
                  ),
                  const SizedBox(height: SkSpace.l),
                  if (list != null)
                    SkSection(
                      children: [
                        for (final entry in list.entries)
                          _ConfigRow(
                            entry: entry,
                            active: entry.id == list.activeId,
                            onSwitch: () => onSwitch(entry.id),
                            onOptions: () => _options(context, entry, list),
                          ),
                      ],
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _options(
    BuildContext context,
    ProviderConfig entry,
    ProviderConfigList list,
  ) async {
    final l = context.l10n;
    final active = entry.id == list.activeId;
    final action = await showSkSheet<String>(
      context: context,
      builder: (context) => SkSheet(
        title: providerConfigName(l, entry),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SkSection(
              children: [
                SkListRow(
                  key: const ValueKey('config-rename'),
                  leading: Icons.edit_outlined,
                  title: l.providerConfigRename,
                  onTap: () => Navigator.of(context).pop('rename'),
                ),
                if (!active)
                  SkListRow(
                    key: const ValueKey('config-delete'),
                    leading: Icons.delete_outline,
                    title: l.commonDelete,
                    destructive: true,
                    onTap: () => Navigator.of(context).pop('delete'),
                  ),
              ],
            ),
            if (active) ...[
              const SizedBox(height: SkSpace.m),
              Text(
                l.providerConfigInUseNote,
                style: SkType.secondary.copyWith(
                  color: SkColors.of(context).textTertiary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    switch (action) {
      case 'rename':
        await _rename(context, entry);
      case 'delete':
        await _delete(context, entry);
    }
  }

  Future<void> _rename(BuildContext context, ProviderConfig entry) async {
    final l = context.l10n;
    final name = await showSkSheet<String>(
      context: context,
      builder: (context) => _RenameSheet(initial: providerConfigName(l, entry)),
    );
    if (name == null || name.trim().isEmpty || !context.mounted) return;
    await _store(context, () => configs.rename(entry.id, name));
  }

  Future<void> _delete(BuildContext context, ProviderConfig entry) async {
    final l = context.l10n;
    final confirmed = await showSkConfirm(
      context: context,
      title: l.providerConfigDeleteTitle,
      message: l.providerConfigDeleteMessage(providerConfigName(l, entry)),
      confirmLabel: l.commonDelete,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await _store(context, () => configs.delete(entry.id));
  }

  Future<void> _store(
    BuildContext context,
    Future<void> Function() change,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.l10n.providerConfigSaveFailed;
    try {
      await change();
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }
}

class _ConfigRow extends StatelessWidget {
  const _ConfigRow({
    required this.entry,
    required this.active,
    required this.onSwitch,
    required this.onOptions,
  });

  final ProviderConfig entry;
  final bool active;
  final VoidCallback onSwitch;
  final VoidCallback onOptions;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final name = providerConfigName(l, entry);
    final subtitle = [
      recognitionProviderLabel(l, entry.recognitionProvider),
      if (entry.fromLink && entry.linkHost.isNotEmpty) entry.linkHost,
    ].join(' · ');
    // Scenes find the row here (M17): on the row's own button node, with its
    // label and selected state.
    return SkListRow(
      key: ValueKey('config-${entry.id}'),
      semanticsIdentifier: 'configs.entry',
      title: name,
      subtitle: subtitle,
      subtitleMaxLines: 2,
      selected: active,
      // The active row stays enabled (VoiceOver would say "dimmed").
      onTap: active ? () {} : onSwitch,
      customSemanticsActions: {
        CustomSemanticsAction(label: l.providerConfigRename): onOptions,
      },
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SkIconButton(
            key: ValueKey('config-options-${entry.id}'),
            icon: Icons.more_horiz_rounded,
            tooltip: l.providerConfigOptions(name),
            size: 22,
            onPressed: onOptions,
          ),
          // The active row's check follows; keep the buttons aligned.
          if (!active) const SizedBox(width: SkSpace.s + 20),
        ],
      ),
    );
  }
}

class _RenameSheet extends StatefulWidget {
  const _RenameSheet({required this.initial});

  final String initial;

  @override
  State<_RenameSheet> createState() => _RenameSheetState();
}

class _RenameSheetState extends State<_RenameSheet> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SkSheet(
      title: l.providerConfigRenameTitle,
      actions: [
        SkButton.secondary(
          label: l.commonCancel,
          expand: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
        ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => SkButton(
            key: const ValueKey('config-rename-save'),
            label: l.commonSave,
            expand: true,
            onPressed: _controller.text.trim().isEmpty ? null : _save,
          ),
        ),
      ],
      child: SkTextArea.field(
        fieldKey: const ValueKey('config-rename-field'),
        controller: _controller,
        textCapitalization: TextCapitalization.sentences,
        label: l.providerConfigNameLabel,
        autofocus: true,
        maxLength: 60,
        onSubmitted: (_) => _save(),
      ),
    );
  }
}
