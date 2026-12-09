import 'package:flutter/material.dart';

import 'package:shinsoku_mobile/l10n/l10n.dart';
import 'package:shinsoku_mobile/ui/ui.dart';

/// zh-hant-01: the Chinese output choices, in sheet order. Values are `ProviderSettings.chineseOutput`.
const chineseOutputValues = ['', 'hans', 'tw', 'hk'];

String chineseOutputLabel(AppLocalizations l, String value) => switch (value) {
  'hans' => l.settingsChineseOutputSimplified,
  'tw' => l.settingsChineseOutputTaiwan,
  'hk' => l.settingsChineseOutputHongKong,
  _ => l.settingsChineseOutputAsRecognized,
};

/// Settings › Recognition row: "Chinese output" with the current choice; opens a sheet with the four choices.
/// zh-hant-02: a pick is stored right away (not with the Save button).
class ChineseOutputRow extends StatelessWidget {
  const ChineseOutputRow({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String value;
  final ValueChanged<String> onChanged;

  Future<void> _pick(BuildContext context) async {
    final picked = await showSkSheet<String>(
      context: context,
      builder: (context) => ChineseOutputSheet(value: value),
    );
    if (picked != null && picked != value) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    // zh-hant-02: identifiers for the tier-B scene (M17), which picks the value here.
    return Semantics(
      container: true,
      identifier: 'settings.chinese-output',
      child: SkListRow(
        key: const ValueKey('chinese-output-row'),
        leading: Icons.text_fields_rounded,
        title: l.settingsChineseOutputTitle,
        subtitle: chineseOutputLabel(l, value),
        chevron: true,
        onTap: () => _pick(context),
      ),
    );
  }
}

/// The choices; pops the chosen value.
class ChineseOutputSheet extends StatelessWidget {
  const ChineseOutputSheet({required this.value, super.key});

  final String value;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = SkColors.of(context);
    return SkSheet(
      title: l.settingsChineseOutputTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SkCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final v in chineseOutputValues)
                  Semantics(
                    container: true,
                    identifier:
                        'chinese-output.${v.isEmpty ? 'as-recognized' : v}',
                    child: SkListRow(
                      key: ValueKey(
                        'chinese-output-${v.isEmpty ? 'as-recognized' : v}',
                      ),
                      title: chineseOutputLabel(l, v),
                      selected: v == value,
                      onTap: () => Navigator.of(context).pop(v),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: SkSpace.m),
          Text(
            l.settingsChineseOutputNote,
            style: SkType.secondary.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}
