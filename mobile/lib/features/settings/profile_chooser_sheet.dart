import 'package:flutter/material.dart';
import 'package:shinsoku_mobile/l10n/l10n.dart';
import 'package:shinsoku_mobile/services/voice_profiles.dart';
import 'package:shinsoku_mobile/ui/ui.dart';

/// What Add profile starts from: a blank profile ([target] null) or a
/// translation into [target].
class ProfileChoice {
  const ProfileChoice.blank() : target = null;
  const ProfileChoice.translate(TranslationTarget this.target);

  final TranslationTarget? target;
}

/// Shows the Add profile chooser; null when cancelled.
Future<ProfileChoice?> showProfileChooser(BuildContext context) {
  return showSkSheet<ProfileChoice>(
    context: context,
    builder: (context) => const ProfileChooserSheet(),
  );
}

/// Blank / Translate to… rows; Translate to… switches the same sheet to the
/// target list (each language in its own name).
class ProfileChooserSheet extends StatefulWidget {
  const ProfileChooserSheet({this.showTargets = false, super.key});

  /// Opens on the target list (host renders).
  final bool showTargets;

  @override
  State<ProfileChooserSheet> createState() => _ProfileChooserSheetState();
}

class _ProfileChooserSheetState extends State<ProfileChooserSheet> {
  late bool _targets = widget.showTargets;

  Widget _group(List<Widget> rows) => ClipRRect(
    borderRadius: BorderRadius.circular(SkShape.control),
    child: ColoredBox(
      color: SkColors.of(context).frame,
      child: Column(children: rows),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SkSheet(
      title: _targets ? l.profileTranslateTitle : l.settingsAddProfile,
      actions: [
        SkButton.secondary(
          label: _targets ? l.commonBack : l.commonCancel,
          expand: true,
          onPressed: _targets
              ? () => setState(() => _targets = false)
              : () => Navigator.of(context).pop(),
        ),
      ],
      child: _targets
          ? _group([
              for (final target in translationTargets)
                SkListRow(
                  key: ValueKey('translate-target-${target.english}'),
                  title: target.endonym,
                  onTap: () => Navigator.of(
                    context,
                  ).pop(ProfileChoice.translate(target)),
                ),
            ])
          : _group([
              SkListRow(
                key: const ValueKey('profile-choice-blank'),
                title: l.profileBlankTitle,
                subtitle: l.profileBlankSubtitle,
                chevron: true,
                onTap: () =>
                    Navigator.of(context).pop(const ProfileChoice.blank()),
              ),
              SkListRow(
                key: const ValueKey('profile-choice-translate'),
                title: l.profileTranslateTitle,
                subtitle: l.profileTranslateSubtitle,
                chevron: true,
                onTap: () => setState(() => _targets = true),
              ),
            ]),
    );
  }
}
