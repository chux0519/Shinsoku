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

/// provider-import-01: asks before a setup link changes anything; true only
/// on Import.
Future<bool> showProviderImportSheet(
  BuildContext context, {
  required ProviderLink link,
  required ProviderSettings current,
}) async {
  final result = await showSkSheet<bool>(
    context: context,
    builder: (context) => ProviderImportSheet(link: link, current: current),
  );
  return result ?? false;
}

/// The confirm sheet: the link's label, one row per change (provider · host,
/// "API key: replaced"). Keys are never shown, in text or Semantics.
class ProviderImportSheet extends StatelessWidget {
  const ProviderImportSheet({
    required this.link,
    required this.current,
    super.key,
  });

  final ProviderLink link;

  /// The stored settings (hosts of URLs the link keeps).
  final ProviderSettings current;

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
    return SkSheet(
      title: l.providerImportTitle,
      actions: [
        SkButton.secondary(
          key: const ValueKey('import-cancel'),
          label: l.commonCancel,
          expand: true,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        Semantics(
          identifier: 'import.confirm',
          child: SkButton(
            key: const ValueKey('import-confirm'),
            label: l.providerImportAction,
            expand: true,
            onPressed: () => Navigator.of(context).pop(true),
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
            l.providerImportOthersKept,
            style: SkType.secondary.copyWith(color: c.textTertiary),
          ),
        ],
      ),
    );
  }
}
