import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shinsoku_mobile/l10n/failure_text.dart';
import 'package:shinsoku_mobile/l10n/l10n.dart';
import 'package:shinsoku_mobile/services/recovered_dictations.dart';
import 'package:shinsoku_mobile/ui/ui.dart';

/// kb-inline-01 K4 (KB3): the keyboard stopped before a dictation was
/// delivered; its audio is offered here, above the transcript, on the Record
/// screen. Insert transcribes it and makes it the latest dictation; Copy
/// transcribes and copies; Discard deletes the audio. One card at a time
/// (newest first); the record button stays the screen's one primary action,
/// so the card uses a secondary button and text buttons only.
class RecoveredCard extends StatelessWidget {
  const RecoveredCard({
    required this.recovered,
    this.enabled = true,
    super.key,
  });

  final RecoveredDictations recovered;

  /// False while recording: the card stays but its actions wait.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: recovered,
      builder: (context, _) {
        final d = recovered.current;
        if (d == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: SkSpace.m),
          child: _card(context, d),
        );
      },
    );
  }

  Widget _card(BuildContext context, RecoveredDictation d) {
    final c = SkColors.of(context);
    final l = context.l10n;
    final phase = recovered.phase;
    final working = phase == RecoveredPhase.working;
    final active = enabled && !working;
    final time = _when(context, d.startedAt);
    final meta = [
      l.recoveredMeta(time, _duration(d.seconds)),
      if (recovered.more > 0) l.recoveredMore(recovered.more),
    ].join(' · ');

    final Widget body = switch (phase) {
      RecoveredPhase.ready => Text(
        l.recoveredBody,
        style: SkType.secondary.copyWith(color: c.textSecondary),
      ),
      RecoveredPhase.working => Row(
        children: [
          const SkActivityIndicator(size: 16),
          const SizedBox(width: SkSpace.s),
          Flexible(
            child: Text(
              l.recoveredTranscribing,
              style: SkType.secondary.copyWith(color: c.textSecondary),
            ),
          ),
        ],
      ),
      RecoveredPhase.transcribed => Text(
        recovered.text ?? '',
        key: const ValueKey('recovered-text'),
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
        style: SkType.body.copyWith(color: c.text),
      ),
      RecoveredPhase.failed => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(Icons.error_outline_rounded, size: 16, color: c.danger),
          ),
          const SizedBox(width: SkSpace.s),
          Expanded(
            child: Text(
              '${l.recoveredFailed} ${describeFailure(l, recovered.error ?? '')}',
              style: SkType.secondary.copyWith(color: c.textSecondary),
            ),
          ),
        ],
      ),
    };

    final failed = phase == RecoveredPhase.failed;
    return Semantics(
      container: true,
      identifier: 'recovered-card',
      child: SkCard(
        key: const ValueKey('recovered-card'),
        padding: const EdgeInsets.fromLTRB(
          SkSpace.l,
          SkSpace.m,
          SkSpace.l,
          SkSpace.m,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.history_rounded, size: 18, color: c.accent),
                const SizedBox(width: SkSpace.s),
                Expanded(
                  child: Text(
                    l.recoveredTitle,
                    style: SkType.title.copyWith(color: c.text),
                  ),
                ),
              ],
            ),
            const SizedBox(height: SkSpace.xs),
            Text(meta, style: SkType.caption.copyWith(color: c.textTertiary)),
            const SizedBox(height: SkSpace.s),
            body,
            const SizedBox(height: SkSpace.m),
            Wrap(
              spacing: SkSpace.s,
              runSpacing: SkSpace.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (failed)
                  SkButton.secondary(
                    key: const ValueKey('recovered-retry'),
                    label: l.recoveredTryAgain,
                    onPressed: active ? recovered.retry : null,
                  )
                else ...[
                  SkButton.secondary(
                    key: const ValueKey('recovered-insert'),
                    label: l.recoveredInsert,
                    busy: working,
                    onPressed: active ? recovered.insert : null,
                  ),
                  SkButton.text(
                    key: const ValueKey('recovered-copy'),
                    label: l.commonCopy,
                    onPressed: active ? recovered.copyText : null,
                  ),
                ],
                SkButton.text(
                  key: const ValueKey('recovered-discard'),
                  label: l.recoveredDiscard,
                  destructive: true,
                  onPressed: active ? recovered.discard : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// "10:42" today, otherwise the date too ("Dec 4, 10:42 AM").
  static String _when(BuildContext context, DateTime at) {
    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(at),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final now = DateTime.now();
    if (at.year == now.year && at.month == now.month && at.day == now.day) {
      return time;
    }
    final locale = Localizations.localeOf(context).toString();
    final day = DateFormat.MMMd(locale);
    return (MediaQuery.alwaysUse24HourFormatOf(context)
            ? day.add_Hm()
            : day.add_jm())
        .format(at);
  }

  /// "0:35", "12:04".
  static String _duration(double seconds) {
    final s = seconds.round().clamp(1, 359999);
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }
}
