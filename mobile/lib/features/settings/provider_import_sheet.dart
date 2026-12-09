import 'package:flutter/material.dart';
import 'package:shinsoku_mobile/l10n/l10n.dart';
import 'package:shinsoku_mobile/services/provider_link.dart';
import 'package:shinsoku_mobile/services/provider_settings.dart';
import 'package:shinsoku_mobile/services/region_defaults.dart';
import 'package:shinsoku_mobile/ui/ui.dart';

/// The link in [uri], or null after telling the person (via [say]) why it
/// was refused; nothing is changed then.
ProviderLink? readProviderLinkOrSay(
  Uri uri,
  AppLocalizations l,
  void Function(String) say,
) {
  try {
    return parseProviderLink(uri);
  } on ProviderLinkException catch (error) {
    say(switch (error.problem) {
      ProviderLinkProblem.newerVersion => l.providerImportNewer,
      ProviderLinkProblem.insecureUrl => l.providerImportInsecure,
      ProviderLinkProblem.tooLong ||
      ProviderLinkProblem.malformed => l.providerImportInvalid,
    });
    return null;
  }
}

/// What the person chose on the confirm sheet (null = Cancel).
enum ProviderImportChoice {
  /// A new configuration from the link, switched to (primary).
  addAndUse,

  /// A new configuration, the one in use stays.
  addOnly,

  /// The configuration from the same source gets the link's values and is
  /// switched to (offered instead of adding a duplicate).
  update,
}

/// provider-import-01 / provider-configs-01: asks before a setup link
/// changes anything. [existingName]: a configuration from the same source
/// (label + host) exists; the sheet then offers Update only. [newName]: the
/// name a new configuration gets.
Future<ProviderImportChoice?> showProviderImportSheet(
  BuildContext context, {
  required ProviderLink link,
  required ProviderSettings current,
  required String newName,
  String? existingName,
}) => showSkSheet<ProviderImportChoice>(
  context: context,
  builder: (context) => ProviderImportSheet(
    link: link,
    current: current,
    newName: newName,
    existingName: existingName,
  ),
);

/// The confirm sheet: the link's label, one row per change (provider · host,
/// "API key: replaced"). Keys are never shown, in text or Semantics.
class ProviderImportSheet extends StatelessWidget {
  const ProviderImportSheet({
    required this.link,
    required this.current,
    required this.newName,
    this.existingName,
    super.key,
  });

  final ProviderLink link;

  /// The settings the link is applied over (hosts of URLs the link keeps):
  /// the live ones, or the existing configuration's for Update.
  final ProviderSettings current;
  final String newName;
  final String? existingName;

  static String _join(List<String> parts) =>
      parts.where((p) => p.isNotEmpty).join(' · ');

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = SkColors.of(context);
    final next = link.applyTo(current);
    final rows = <Widget>[];
    final asr = link.asr;
    if (asr != null) {
      final soniox = asr.provider == speechProviderSoniox;
      rows.add(
        SkListRow(
          key: const ValueKey('import-recognition'),
          leading: Icons.mic_none_rounded,
          title: l.settingsSectionRecognition,
          subtitle: _join([
            // i18n-ignore-start: brand names
            soniox ? 'Soniox' : 'Bailian',
            // i18n-ignore-end
            providerLinkHost(
              soniox ? next.sonioxRealtimeUrl : next.bailianRealtimeUrl,
            ),
            asr.model,
          ]),
          subtitleMaxLines: 2,
        ),
      );
      if (asr.key.isNotEmpty) {
        rows.add(
          SkListRow(
            key: const ValueKey('import-recognition-key'),
            leading: Icons.key_outlined,
            title: l.providerImportKeyReplaced,
          ),
        );
      }
    }
    final polish = link.polish;
    if (polish != null) {
      rows.add(
        SkListRow(
          key: const ValueKey('import-polish'),
          leading: Icons.translate_rounded,
          title: l.settingsPostProcessingTitle,
          subtitle: _join([
            next.effectivePolishModel,
            providerLinkHost(next.effectivePolishBase),
          ]),
          subtitleMaxLines: 2,
        ),
      );
      if (polish.key.isNotEmpty) {
        rows.add(
          SkListRow(
            key: const ValueKey('import-polish-key'),
            leading: Icons.key_outlined,
            title: l.providerImportKeyReplaced,
          ),
        );
      }
    }
    final existing = existingName;
    void pick(ProviderImportChoice choice) => Navigator.of(context).pop(choice);
    return SkSheet(
      title: l.providerImportTitle,
      actions: [
        SkButton.secondary(
          key: const ValueKey('import-cancel'),
          label: l.commonCancel,
          expand: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
        // Scenes find the primary action here (M17).
        Semantics(
          identifier: 'import.confirm',
          child: SkButton(
            key: const ValueKey('import-confirm'),
            label: existing == null
                ? l.providerImportAddAndUse
                : l.providerImportUpdate,
            expand: true,
            onPressed: () => pick(
              existing == null
                  ? ProviderImportChoice.addAndUse
                  : ProviderImportChoice.update,
            ),
          ),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            link.label.isEmpty
                ? l.providerImportIntro
                : l.providerImportIntroFrom(link.label),
            style: SkType.body.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: SkSpace.m),
          // Scenes find the list of changes here (M17).
          Semantics(
            container: true,
            identifier: 'import.changes',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(SkShape.control),
              child: ColoredBox(
                color: c.frame,
                child: Column(children: rows),
              ),
            ),
          ),
          const SizedBox(height: SkSpace.m),
          Text(
            existing == null
                ? l.providerImportAddsConfig(newName)
                : l.providerImportUpdatesConfig(existing),
            style: SkType.secondary.copyWith(color: c.textTertiary),
          ),
          if (existing == null) ...[
            const SizedBox(height: SkSpace.s),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Semantics(
                identifier: 'import.add-only',
                child: SkButton.text(
                  key: const ValueKey('import-add-only'),
                  label: l.providerImportAddOnly,
                  onPressed: () => pick(ProviderImportChoice.addOnly),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
