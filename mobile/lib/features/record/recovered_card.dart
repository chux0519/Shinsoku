import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:shinsoku_mobile/l10n/failure_text.dart';
import 'package:shinsoku_mobile/l10n/l10n.dart';
import 'package:shinsoku_mobile/services/recovered_dictations.dart';
import 'package:shinsoku_mobile/ui/ui.dart';

/// kb-inline-01 K4 (KB3): the keyboard stopped before a dictation was
/// delivered; its audio is offered here, above the transcript, on the Record
/// screen. Insert transcribes it and makes it the latest dictation; Copy
/// transcribes and copies; Discard deletes the audio. A dropped dictation
/// whose first words were already delivered says so and offers Try again
/// (the whole audio) before Insert, so nothing is inserted twice blindly.
///
/// Compact (coordinator review of #71): title + meta + actions; the
/// explanation sits behind the info button, text and errors are clipped to
/// two lines, so the profile picker and the record button stay on screen in
/// every posture and at 200 % text. The record button stays the screen's one
/// primary action: a secondary button and text buttons only. When even the
/// compact card does not fit the space it is given (iPhone Duo folded: the
/// Record pane is half a screen), it shrinks to one row that opens the full
/// card in a sheet.
class RecoveredCard extends StatefulWidget {
  const RecoveredCard({
    required this.recovered,
    this.enabled = true,
    this.alwaysFull = false,
    super.key,
  });

  final RecoveredDictations recovered;

  /// False while recording: the card stays but its actions wait.
  final bool enabled;

  /// Never the one-row form (inside the sheet).
  final bool alwaysFull;

  @override
  State<RecoveredCard> createState() => _RecoveredCardState();
}

class _RecoveredCardState extends State<RecoveredCard> {
  var _about = false;

  /// The full card's height at the current width (measured offstage).
  double? _fullHeight;

  void _measured(double height) {
    if (_fullHeight != null && (height - _fullHeight!).abs() < 0.5) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _fullHeight = height);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.recovered,
      builder: (context, _) {
        final d = widget.recovered.current;
        if (d == null) return const SizedBox.shrink();
        return LayoutBuilder(
          builder: (context, box) {
            const gap = EdgeInsets.only(bottom: SkSpace.m);
            if (widget.alwaysFull || !box.hasBoundedHeight) {
              return Padding(padding: gap, child: _card(context, d));
            }
            final full = _fullHeight;
            final fits = full == null || full + SkSpace.m <= box.maxHeight;
            return Stack(
              children: [
                Offstage(
                  child: UnconstrainedBox(
                    constrainedAxis: Axis.horizontal,
                    alignment: Alignment.topCenter,
                    child: _MeasureHeight(
                      onHeight: _measured,
                      child: _card(context, d),
                    ),
                  ),
                ),
                if (fits)
                  SingleChildScrollView(
                    child: Padding(padding: gap, child: _card(context, d)),
                  )
                else
                  Padding(padding: gap, child: _row(context, d)),
              ],
            );
          },
        );
      },
    );
  }

  /// One row: what it is and how long; tap → the full card in a sheet.
  Widget _row(BuildContext context, RecoveredDictation d) {
    final c = SkColors.of(context);
    final l = context.l10n;
    final partial = d.partial != null;
    return SkCard(
      key: const ValueKey('recovered-row'),
      semanticLabel: l.recoveredTitle,
      padding: const EdgeInsets.symmetric(horizontal: SkSpace.l),
      onTap: () => showSkSheet<void>(
        context: context,
        builder: (_) => _RecoveredSheet(
          recovered: widget.recovered,
          enabled: widget.enabled,
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: SkShape.minTarget),
        child: Row(
          children: [
            Icon(
              partial ? Icons.warning_amber_rounded : Icons.history_rounded,
              size: 18,
              color: partial ? c.warning : c.accent,
            ),
            const SizedBox(width: SkSpace.s),
            Expanded(
              child: Text(
                l.recoveredRow(_duration(d.seconds)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SkType.title.copyWith(color: c.text),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: c.textTertiary),
          ],
        ),
      ),
    );
  }

  Widget _card(BuildContext context, RecoveredDictation d) {
    final c = SkColors.of(context);
    final l = context.l10n;
    final recovered = widget.recovered;
    final phase = recovered.phase;
    final working = phase == RecoveredPhase.working;
    final active = widget.enabled && !working;
    final meta = [
      l.recoveredMeta(_when(context, d.startedAt), _duration(d.seconds)),
      if (recovered.more > 0) l.recoveredMore(recovered.more),
    ].join(' · ');
    final secondary = SkType.secondary.copyWith(color: c.textSecondary);

    Widget line(IconData icon, Color color, String text, {Key? key}) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: SkSpace.s),
        Expanded(
          child: Text(
            text,
            key: key,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: secondary,
          ),
        ),
      ],
    );

    final partial = switch (d.partial) {
      RecoveredPartial.inserted => l.recoveredPartialInserted,
      RecoveredPartial.latest => l.recoveredPartialLatest,
      null => null,
    };

    final Widget? body = switch (phase) {
      RecoveredPhase.ready => null,
      RecoveredPhase.working => Row(
        children: [
          const SkActivityIndicator(size: 16),
          const SizedBox(width: SkSpace.s),
          Flexible(
            child: Text(
              l.recoveredTranscribing,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: secondary,
            ),
          ),
        ],
      ),
      RecoveredPhase.transcribed => Text(
        recovered.text ?? '',
        key: const ValueKey('recovered-text'),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: SkType.body.copyWith(color: c.text),
      ),
      RecoveredPhase.failed => line(
        Icons.error_outline_rounded,
        c.danger,
        '${l.recoveredFailed} ${describeFailure(l, recovered.error ?? '')}',
      ),
    };

    // A partial dictation is transcribed whole first (Try again), never
    // inserted blindly; a failure offers Try again too.
    final retryFirst =
        phase == RecoveredPhase.failed ||
        (partial != null && phase != RecoveredPhase.transcribed);

    return Semantics(
      container: true,
      identifier: 'recovered-card',
      child: SkCard(
        key: const ValueKey('recovered-card'),
        padding: const EdgeInsetsDirectional.fromSTEB(
          SkSpace.l,
          SkSpace.xs,
          SkSpace.xs,
          SkSpace.s,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.history_rounded, size: 18, color: c.accent),
                const SizedBox(width: SkSpace.s),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: l.recoveredTitle,
                          style: SkType.title.copyWith(color: c.text),
                        ),
                        TextSpan(
                          text: '  $meta',
                          style: SkType.caption.copyWith(color: c.textTertiary),
                        ),
                      ],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SkIconButton(
                  key: const ValueKey('recovered-about'),
                  icon: _about
                      ? Icons.expand_less_rounded
                      : Icons.info_outline_rounded,
                  tooltip: l.recoveredAbout,
                  onPressed: () => setState(() => _about = !_about),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: SkSpace.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_about)
                    Padding(
                      padding: const EdgeInsets.only(bottom: SkSpace.s),
                      child: Text(
                        l.recoveredBody,
                        key: const ValueKey('recovered-about-text'),
                        style: secondary,
                      ),
                    ),
                  if (partial != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: SkSpace.s),
                      child: line(
                        Icons.warning_amber_rounded,
                        c.warning,
                        partial,
                        key: const ValueKey('recovered-partial'),
                      ),
                    ),
                  if (body != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: SkSpace.s),
                      child: body,
                    ),
                ],
              ),
            ),
            Wrap(
              spacing: SkSpace.s,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (retryFirst)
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
    final now = DateTime.now();
    if (at.year == now.year && at.month == now.month && at.day == now.day) {
      return MaterialLocalizations.of(context).formatTimeOfDay(
        TimeOfDay.fromDateTime(at),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
      );
    }
    final day = DateFormat.MMMd(Localizations.localeOf(context).toString());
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

/// The full card in a sheet (from the one-row form); closes once the journal
/// it was opened for is gone (inserted or discarded).
class _RecoveredSheet extends StatefulWidget {
  const _RecoveredSheet({required this.recovered, required this.enabled});

  final RecoveredDictations recovered;
  final bool enabled;

  @override
  State<_RecoveredSheet> createState() => _RecoveredSheetState();
}

class _RecoveredSheetState extends State<_RecoveredSheet> {
  late final String? _id = widget.recovered.current?.id;

  @override
  void initState() {
    super.initState();
    widget.recovered.addListener(_changed);
  }

  @override
  void dispose() {
    widget.recovered.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (widget.recovered.current?.id != _id && mounted) {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final margin = SkSpace.margin(MediaQuery.sizeOf(context).width);
    return SkSheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(margin, SkSpace.s, margin, SkSpace.l),
        child: RecoveredCard(
          recovered: widget.recovered,
          enabled: widget.enabled,
          alwaysFull: true,
        ),
      ),
    );
  }
}

/// Reports its child's height after layout.
class _MeasureHeight extends SingleChildRenderObjectWidget {
  const _MeasureHeight({required this.onHeight, super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasureHeight(onHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderMeasureHeight renderObject,
  ) {
    renderObject.onHeight = onHeight;
  }
}

class _RenderMeasureHeight extends RenderProxyBox {
  _RenderMeasureHeight(this.onHeight);

  ValueChanged<double> onHeight;

  @override
  void performLayout() {
    super.performLayout();
    onHeight(size.height);
  }
}
