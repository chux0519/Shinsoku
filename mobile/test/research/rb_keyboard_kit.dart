// Research B (kb-inline-01, #56–#58): a Flutter stand-in for the Shinsoku
// keyboard extension, for host-rendered mockups only. It mirrors the geometry of
// mobile/ios/ShinsokuKeyboard/KeyboardViewController.swift (226 pt on iPhone 17,
// 8 pt margins and spacing, 28 pt status row, 48 pt edit row, Record 42 % of the
// main row) and the DESIGN.md tokens (SkColors). Not product code: the real
// keyboard is UIKit; these are sketches of options for the user to pick from.
import 'package:flutter/material.dart';
import 'package:shinsoku_mobile/ui/tokens.dart';

/// iPhone 17 portrait: 402 pt wide, keyboard 226 pt (width ≥ 400).
const kbWidth = 402.0;
const kbHeight = 226.0;
const kbMargin = 8.0;
const kbSpacing = 8.0;
const kbStatusRow = 28.0;
const kbEditRow = 48.0;
const kbRadius = 10.0;

enum KbKeyStyle { raised, accent, danger, subtle, ghost }

SkColors kbColors(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? SkColors.dark
    : SkColors.light;

/// A key: icon and/or title, horizontal or stacked.
class KbKey extends StatelessWidget {
  const KbKey({
    super.key,
    this.icon,
    this.label,
    this.caption,
    this.style = KbKeyStyle.raised,
    this.vertical = false,
    this.dimmed = false,
    this.iconSize = 20,
    this.flex = 1,
  });

  final IconData? icon;
  final String? label;

  /// Second line under the title (vertical keys only), e.g. "Opens Shinsoku".
  final String? caption;
  final KbKeyStyle style;
  final bool vertical;
  final bool dimmed;
  final double iconSize;
  final int flex;

  @override
  Widget build(BuildContext context) {
    final c = kbColors(context);
    final (Color fill, Color fg) = switch (style) {
      KbKeyStyle.raised => (c.raised, c.text),
      KbKeyStyle.accent => (c.accent, c.onAccent),
      KbKeyStyle.danger => (c.danger, c.onAccent),
      KbKeyStyle.subtle => (c.accentSubtle, c.text),
      KbKeyStyle.ghost => (Colors.transparent, c.textSecondary),
    };
    final color = dimmed ? fg.withValues(alpha: 0.38) : fg;
    final parts = <Widget>[
      if (icon != null) Icon(icon, size: iconSize, color: color),
      if (icon != null && label != null)
        SizedBox(width: vertical ? 0 : 6, height: vertical ? 4 : 0),
      if (label != null)
        Flexible(
          child: Text(
            label!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: vertical ? FontWeight.w600 : FontWeight.w400,
              color: color,
            ),
          ),
        ),
      if (vertical && caption != null)
        Text(
          caption!,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, color: color.withValues(alpha: 0.8)),
        ),
    ];
    return Container(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(kbRadius),
        border: style == KbKeyStyle.ghost
            ? Border.all(color: c.hairline)
            : null,
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: vertical
          ? Column(mainAxisSize: MainAxisSize.min, children: parts)
          : Row(mainAxisSize: MainAxisSize.min, children: parts),
    );
  }
}

/// Status text with an icon (DESIGN §5 SkStatusLine in the keyboard).
class KbStatus extends StatelessWidget {
  const KbStatus(this.text, {super.key, this.icon = Icons.mic_none, this.tint});

  final String text;
  final IconData icon;

  /// Null = text-secondary.
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final c = kbColors(context);
    final color = tint ?? c.textSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, color: color),
          ),
        ),
      ],
    );
  }
}

/// A small pill: profile name, a quick action, a chip in a strip.
class KbPill extends StatelessWidget {
  const KbPill(
    this.label, {
    super.key,
    this.icon,
    this.trailing,
    this.selected = false,
    this.accent = false,
    this.height = 28,
    this.locked = false,
  });

  final String label;
  final IconData? icon;
  final IconData? trailing;
  final bool selected;

  /// Accent text, no fill (a text action such as "Undo").
  final bool accent;
  final double height;

  /// Shows a small "Pro" lock after the name.
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final c = kbColors(context);
    final fg = accent ? c.accent : c.text;
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: selected
            ? c.accentSubtle
            : accent
            ? Colors.transparent
            : c.raised,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (selected) ...[
            Icon(Icons.check, size: 14, color: fg),
            const SizedBox(width: 4),
          ] else if (icon != null) ...[
            Icon(icon, size: 15, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected || accent
                    ? FontWeight.w600
                    : FontWeight.w400,
                color: fg,
              ),
            ),
          ),
          if (locked) ...[
            const SizedBox(width: 4),
            Icon(Icons.lock_outline, size: 12, color: c.textTertiary),
          ],
          if (trailing != null) ...[
            const SizedBox(width: 2),
            Icon(trailing, size: 16, color: c.textSecondary),
          ],
        ],
      ),
    );
  }
}

/// The keyboard: status row on top, then [body] (by default the main row
/// Insert · Record · Delete and the edit row space · return).
class KbKeyboard extends StatelessWidget {
  const KbKeyboard({
    super.key,
    required this.status,
    this.body,
    this.record,
    this.insert,
    this.width = kbWidth,
    this.height = kbHeight,
    this.overlay,
  });

  /// The 28 pt row (status, profile, globe). Null = no status row (the body
  /// takes its height).
  final Widget? status;
  final Widget? body;

  /// Replaces the Record key in the default body.
  final Widget? record;

  /// Replaces the Insert key in the default body.
  final Widget? insert;
  final double width;
  final double height;

  /// Drawn over the main and edit rows (trays, cards).
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    final c = kbColors(context);
    final main = body ?? defaultBody(record: record, insert: insert);
    return Container(
      width: width,
      height: height,
      color: c.frame,
      padding: const EdgeInsets.fromLTRB(kbMargin, 4, kbMargin, kbMargin),
      child: Column(
        children: [
          if (status != null) ...[
            SizedBox(height: kbStatusRow, child: status),
            const SizedBox(height: kbSpacing),
          ],
          Expanded(
            child: overlay == null
                ? main
                : Stack(fit: StackFit.expand, children: [main, overlay!]),
          ),
        ],
      ),
    );
  }

  static Widget defaultBody({Widget? record, Widget? insert}) => Column(
    children: [
      Expanded(
        child: mainRow(record: record, insert: insert),
      ),
      const SizedBox(height: kbSpacing),
      SizedBox(height: kbEditRow, child: editRow()),
    ],
  );

  static Widget mainRow({Widget? record, Widget? insert}) => LayoutBuilder(
    builder: (context, box) {
      final recordWidth = box.maxWidth * 0.42;
      final rest = box.maxWidth - recordWidth - 2 * kbSpacing;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: rest * 1.4 / 2.4,
            child:
                insert ??
                const KbKey(icon: Icons.input, label: 'Insert', vertical: true),
          ),
          const SizedBox(width: kbSpacing),
          SizedBox(
            width: recordWidth,
            child:
                record ??
                const KbKey(
                  icon: Icons.mic,
                  label: 'Record',
                  style: KbKeyStyle.accent,
                  vertical: true,
                  iconSize: 24,
                ),
          ),
          const SizedBox(width: kbSpacing),
          SizedBox(
            width: rest / 2.4,
            child: const KbKey(icon: Icons.backspace_outlined),
          ),
        ],
      );
    },
  );

  static Widget editRow() => LayoutBuilder(
    builder: (context, box) => Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Expanded(child: KbKey(label: 'space')),
        const SizedBox(width: kbSpacing),
        SizedBox(
          width: box.maxWidth * 0.3,
          child: const KbKey(label: 'return'),
        ),
      ],
    ),
  );
}

/// Status row: status on the left, then [trailing] (profile pill), then the
/// globe key.
class KbStatusRow extends StatelessWidget {
  const KbStatusRow({
    super.key,
    required this.status,
    this.trailing,
    this.globe = true,
  });

  final Widget status;
  final Widget? trailing;
  final bool globe;

  @override
  Widget build(BuildContext context) {
    final c = kbColors(context);
    return Row(
      children: [
        const SizedBox(width: 4),
        Expanded(
          child: Align(alignment: Alignment.centerLeft, child: status),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        if (globe)
          SizedBox(
            width: 40,
            child: Icon(Icons.language, size: 20, color: c.textSecondary),
          ),
      ],
    );
  }
}

/// A fake host app (a chat field) above the keyboard, to show what was
/// inserted. [inserted] is drawn with an accent-subtle wash (only in the mockup:
/// the real field shows no highlight) so the reader sees the keyboard's text.
class KbHost extends StatelessWidget {
  const KbHost({
    super.key,
    this.before = '',
    this.inserted = '',
    this.after = '',
    this.height = 110,
    this.width = kbWidth,
    this.note,
  });

  final String before;
  final String inserted;
  final String after;
  final double height;
  final double width;

  /// A caption over the field (what the mockup shows), text-tertiary.
  final String? note;

  @override
  Widget build(BuildContext context) {
    final c = kbColors(context);
    final style = TextStyle(fontSize: 15, color: c.text, height: 1.35);
    return Container(
      width: width,
      height: height,
      color: c.canvas,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (note != null)
            Text(
              note!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: c.textTertiary),
            ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: c.raised,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text.rich(
              TextSpan(
                style: style,
                children: [
                  TextSpan(text: before),
                  TextSpan(
                    text: inserted,
                    style: TextStyle(backgroundColor: c.accentSubtle),
                  ),
                  TextSpan(
                    text: '|',
                    style: TextStyle(
                      color: c.accent,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                  TextSpan(text: after),
                ],
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// A panel drawn over the keyboard's rows (tray, card): raised, radius 14.
class KbPanel extends StatelessWidget {
  const KbPanel({super.key, required this.child, this.padding = 10});

  final Widget child;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final c = kbColors(context);
    return Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: c.raised,
        borderRadius: BorderRadius.circular(14),
      ),
      child: child,
    );
  }
}

/// Live words: committed in text colour, pending in text-tertiary (DESIGN §7).
class KbLiveText extends StatelessWidget {
  const KbLiveText(
    this.committed, {
    super.key,
    this.pending = '',
    this.maxLines = 2,
    this.fontSize = 15,
  });

  final String committed;
  final String pending;
  final int maxLines;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final c = kbColors(context);
    return Text.rich(
      TextSpan(
        style: TextStyle(fontSize: fontSize, color: c.text, height: 1.35),
        children: [
          TextSpan(text: committed),
          TextSpan(
            text: pending,
            style: TextStyle(color: c.textTertiary),
          ),
        ],
      ),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// The mockup frame: optional host above, keyboard below, a label strip on top
/// naming the option (outside the device area).
class KbScene extends StatelessWidget {
  const KbScene({
    super.key,
    required this.label,
    required this.keyboard,
    this.host,
    this.width = kbWidth,
  });

  final String label;
  final Widget keyboard;
  final Widget? host;
  final double width;

  @override
  Widget build(BuildContext context) {
    final c = kbColors(context);
    return SizedBox(
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: c.canvas,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: c.textSecondary,
              ),
            ),
          ),
          host ?? KbHost(width: width),
          keyboard,
        ],
      ),
    );
  }
}

/// The profile control in the status row, as in research A: the name in
/// text-secondary + an up/down chevron, no fill. [dimmed] while listening
/// (no switching mid-dictation).
class KbProfile extends StatelessWidget {
  const KbProfile(this.name, {super.key, this.dimmed = false});

  final String name;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final c = kbColors(context);
    final color = dimmed ? c.textTertiary : c.textSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(name, style: TextStyle(fontSize: 13, color: color)),
        const SizedBox(width: 2),
        Icon(Icons.unfold_more, size: 16, color: color),
        const SizedBox(width: 4),
      ],
    );
  }
}

/// A status-row chip (research A's "What I said"): raised pill, icon + label.
class KbChip extends StatelessWidget {
  const KbChip(this.label, {super.key, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => KbPill(label, icon: icon);
}

/// Research A #53 B: the live-text pane in place of Insert + Record (raised,
/// radius 14, 1.5 pt outline: danger = mic live, warning = stopped with a
/// problem), with a right column of two stacked keys where Delete was.
class KbPaneBody extends StatelessWidget {
  const KbPaneBody({
    super.key,
    required this.pane,
    required this.top,
    required this.bottom,
    this.outline,
  });

  final Widget pane;
  final Widget top;
  final Widget bottom;

  /// Null = no outline.
  final Color? outline;

  @override
  Widget build(BuildContext context) {
    final c = kbColors(context);
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              final column = (box.maxWidth - kbSpacing) * 0.3;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                      decoration: BoxDecoration(
                        color: c.raised,
                        borderRadius: BorderRadius.circular(14),
                        border: outline == null
                            ? null
                            : Border.all(color: outline!, width: 1.5),
                      ),
                      child: pane,
                    ),
                  ),
                  const SizedBox(width: kbSpacing),
                  SizedBox(
                    width: column,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(flex: 3, child: top),
                        const SizedBox(height: kbSpacing),
                        Expanded(flex: 2, child: bottom),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: kbSpacing),
        SizedBox(height: kbEditRow, child: KbKeyboard.editRow()),
      ],
    );
  }
}
