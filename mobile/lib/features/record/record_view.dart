import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:shinsoku_mobile/services/capture_types.dart';
import 'package:shinsoku_mobile/services/live_transcript.dart';
import 'package:shinsoku_mobile/services/smoke_test.dart';
import 'package:shinsoku_mobile/services/voice_profiles.dart';
import 'package:shinsoku_mobile/ui/ui.dart';
import 'package:shinsoku_mobile/l10n/l10n.dart';

/// Text for the Record area that changed elsewhere (Drafts edited the
/// Record screen's draft). A new [revision] replaces the area's text once.
@immutable
class RecordExternalEdit {
  const RecordExternalEdit(this.revision, this.text);

  final int revision;
  final String text;
}

/// DESIGN §7 Record (home), live-01 "the transcript is the text field":
/// status line, one borderless transcript area that fills live while
/// listening and is edited in place afterwards, the profile selector, and a
/// bottom row Copy · Record/Stop · Done. Errors stay inline on the status
/// line with their fix.
class RecordView extends StatefulWidget {
  const RecordView({
    required this.profiles,
    required this.selectedProfileIndex,
    required this.captureState,
    required this.microphoneAllowed,
    required this.smokeTestStatus,
    required this.onProfileSelected,
    required this.onCapturePressed,
    this.transcript,
    this.onSaveText,
    this.onCopyText,
    this.onDoneText,
    this.externalEdit,
    this.onOpenMicrophoneSettings,
    this.onOpenSettings,
    this.profileReason,
    this.recovered,
    super.key,
  });

  final List<VoiceProfile> profiles;
  final int selectedProfileIndex;
  final CaptureState captureState;
  final bool microphoneAllowed;
  final SmokeTestStatus? smokeTestStatus;
  final ValueChanged<int> onProfileSelected;
  final VoidCallback onCapturePressed;

  /// Live words from the transcription service (T1). Without it (or while it
  /// is idle) the area follows [captureState] and the status's transcript.
  final ValueListenable<LiveTranscript>? transcript;

  /// Done, or a new recording over unsaved edits: the edited text goes into
  /// the draft this recording made (L3: never a second draft).
  final ValueChanged<String>? onSaveText;

  /// Copy: save like [onSaveText], then publish the text as the latest for
  /// the keyboard's Insert and the clipboard.
  final ValueChanged<String>? onCopyText;

  /// Done after an edit: save like [onSaveText] and republish the text as the
  /// keyboard's latest (coordinator decision 2026-11-19). Falls back to
  /// [onSaveText].
  final ValueChanged<String>? onDoneText;

  /// The Record screen's draft was edited elsewhere; see [RecordExternalEdit].
  final RecordExternalEdit? externalEdit;

  /// Fix for "Microphone access is off".
  final VoidCallback? onOpenMicrophoneSettings;

  /// Fix for missing provider settings (switches to the Settings tab).
  final VoidCallback? onOpenSettings;

  /// "Chat · set by you": which profile is active and why (profile-01).
  final String? profileReason;

  /// kb-inline-01 K4: the "Recovered" card (`RecoveredCard`), shown above the
  /// transcript while idle and not editing.
  final Widget? recovered;

  @override
  State<RecordView> createState() => RecordViewState();
}

class RecordViewState extends State<RecordView> {
  final _controller = SkTranscriptController();
  final _focus = FocusNode(debugLabel: 'transcript');

  /// Keeps the transcript field's element (and the IME link) when the
  /// Recovered card comes or goes around it.
  final _transcriptKey = GlobalKey(debugLabel: 'record-transcript');

  /// The phase the area last showed.
  LivePhase _phase = LivePhase.idle;

  /// The text as last saved or loaded; edits are what differs from it.
  String _baseline = '';

  /// The result text last loaded into the area (a new result reloads).
  String? _loaded;

  @override
  void initState() {
    super.initState();
    widget.transcript?.addListener(_onLive);
    _controller.addListener(_onChanged);
    _focus.addListener(_onChanged);
    _sync(duringBuild: false);
  }

  @override
  void didUpdateWidget(RecordView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget;
    if (old.transcript != widget.transcript) {
      old.transcript?.removeListener(_onLive);
      widget.transcript?.addListener(_onLive);
    }
    final edit = widget.externalEdit;
    if (edit != null &&
        edit.revision != old.externalEdit?.revision &&
        !_readOnly &&
        edit.text != _controller.text) {
      _controller.showText(edit.text);
      _baseline = edit.text;
    }
    _sync(duringBuild: true);
  }

  @override
  void dispose() {
    widget.transcript?.removeListener(_onLive);
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onLive() => setState(() => _sync(duringBuild: false));

  void _onChanged() => setState(() {});

  /// What the area shows: the live transcript when the service has one,
  /// otherwise derived from the capture state and status (batch providers,
  /// smoke runs).
  LiveTranscript get _effective {
    final live = widget.transcript?.value;
    if (live != null && live.phase != LivePhase.idle) return live;
    final status = widget.smokeTestStatus;
    final text = status?.transcript ?? '';
    return switch (widget.captureState) {
      CaptureState.listening => const LiveTranscript(
        phase: LivePhase.listening,
      ),
      CaptureState.processing => const LiveTranscript(
        phase: LivePhase.processing,
      ),
      CaptureState.idle when status != null && status.failed => LiveTranscript(
        phase: LivePhase.failed,
        error: status.detail,
      ),
      CaptureState.idle when status != null && text.isNotEmpty =>
        LiveTranscript(committed: text, phase: LivePhase.done),
      CaptureState.idle => LiveTranscript.idle,
    };
  }

  static bool _isLive(LivePhase p) => switch (p) {
    LivePhase.connecting ||
    LivePhase.listening ||
    LivePhase.finishing ||
    LivePhase.processing => true,
    _ => false,
  };

  bool get _readOnly => _isLive(_phase);

  bool get _dirty =>
      !_readOnly &&
      _controller.text.trim().isNotEmpty &&
      _controller.text != _baseline;

  void _sync({required bool duringBuild}) {
    final t = _effective;
    final previous = _phase;
    switch (t.phase) {
      case LivePhase.connecting:
      case LivePhase.listening:
      case LivePhase.finishing:
      case LivePhase.processing:
        if (!_isLive(previous)) {
          // A new recording reuses the area: unsaved edits go to their draft
          // first, with any IME composition committed (L3, L4).
          _keepEdits(later: duringBuild);
          _focus.unfocus();
        }
        // Processing shows the raw words dimmed until the result swaps in.
        _controller.showLive(
          t.committed,
          t.phase == LivePhase.processing ? '' : t.pending,
        );
      case LivePhase.done:
        if (previous != LivePhase.done || t.committed != _loaded) {
          _controller.showText(t.committed);
          _baseline = t.committed;
          _loaded = t.committed;
        }
      case LivePhase.failed:
        // Words heard before the failure (committed + pending) stay; the
        // shell keeps them as this recording's draft (L2/L3).
        final heard = t.text;
        if (heard.isNotEmpty &&
            (previous != LivePhase.failed || heard != _loaded)) {
          _controller.showText(heard);
          _baseline = heard;
          _loaded = heard;
        } else if (_controller.hasPending) {
          _controller.showText(_controller.text);
        }
      case LivePhase.idle:
        if (_controller.hasPending) _controller.showText(_controller.text);
    }
    // Last: _keepEdits above judges edits by the phase the area showed.
    _phase = t.phase;
  }

  /// Saves unsaved edits (IME composition committed first) into the
  /// current draft. The shell calls this before any recording starts (L3/L4).
  void keepEdits() => _keepEdits();

  void _keepEdits({bool later = false}) {
    _controller.commitComposing();
    if (!_dirty) return;
    final text = _controller.text;
    _baseline = text;
    final save = widget.onSaveText;
    if (save == null) return;
    if (later) {
      WidgetsBinding.instance.addPostFrameCallback((_) => save(text));
    } else {
      save(text);
    }
  }

  void _record() {
    if (!_readOnly) {
      _keepEdits();
      _focus.unfocus();
    }
    widget.onCapturePressed();
  }

  void _done() {
    _controller.commitComposing();
    if (_dirty) {
      final text = _controller.text;
      _baseline = text;
      (widget.onDoneText ?? widget.onSaveText)?.call(text);
    }
    _focus.unfocus();
    setState(() {});
  }

  void _copy() {
    _controller.commitComposing();
    final text = _controller.text;
    _baseline = text;
    widget.onCopyText?.call(text);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.smokeTestStatus;
    final microphoneBlocked =
        status != null &&
        status.failed &&
        status.fix == StatusFix.microphone &&
        !widget.microphoneAllowed;
    final c = SkColors.of(context);
    // Editing: the header and the profile selector step aside so the text
    // and the bottom row fit above the software keyboard.
    final editing = _focus.hasFocus && !_readOnly;
    final hasText = _controller.text.trim().isNotEmpty;
    final canCopy = !_readOnly && hasText && widget.onCopyText != null;
    final canDone = editing || _dirty;

    return LayoutBuilder(
      builder: (context, constraints) {
        final insets = skPageInsets(context, constraints.maxWidth);
        final safe = MediaQuery.paddingOf(context);
        // A short pane (iPhone Duo tabletop) drops the page title: the
        // status line already says where you are.
        final showHeader = !editing && constraints.maxHeight >= 560;
        final showRecovered =
            widget.recovered != null &&
            !editing &&
            widget.captureState == CaptureState.idle;
        final transcript = KeyedSubtree(
          key: _transcriptKey,
          child: SkTranscriptArea(
            key: const ValueKey('record-transcript'),
            fieldKey: const ValueKey('record-transcript-field'),
            semanticsIdentifier: 'transcript-area',
            controller: _controller,
            focusNode: _focus,
            readOnly: _readOnly,
            dimmed: _phase == LivePhase.processing,
            followEnd: _readOnly,
            minHeight: 72,
            // With the Recovered card up the hint would
            // only be squeezed (the card says what to do).
            placeholder: showRecovered
                ? null
                : switch (_phase) {
                    LivePhase.connecting || LivePhase.listening =>
                      context.l10n.recordListeningPlaceholder,
                    LivePhase.idle => context.l10n.recordPlaceholder,
                    _ => null,
                  },
          ),
        );
        return CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: insets.copyWith(
                  top: safe.top + SkSpace.s,
                  bottom: safe.bottom + (editing ? SkSpace.s : SkSpace.l),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (showHeader)
                      const SkPageHeader(title: 'Shinsoku'), // brand
                    _statusLine(context, status),
                    if (widget.profileReason != null)
                      Padding(
                        padding: const EdgeInsets.only(top: SkSpace.xs),
                        child: Text(
                          widget.profileReason!,
                          key: const ValueKey('record-profile-reason'),
                          style: SkType.secondary.copyWith(
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                    const SizedBox(height: SkSpace.l),
                    // Keyed: the header and selector come and go with focus;
                    // the field must keep its element (and the IME link).
                    // K4: the Recovered card shares this slot with the
                    // transcript and scrolls inside it, so it never pushes
                    // the profile picker or the record button off screen.
                    // K4: with the Recovered card up, it shares this slot
                    // with the transcript and scrolls inside it, so it never
                    // pushes the profile picker or the record button off
                    // screen. Without it the slot is the transcript alone
                    // (the global key carries the field across both).
                    Expanded(
                      key: const ValueKey('record-transcript-slot'),
                      child: showRecovered
                          ? _SlotIntrinsicHeight(
                              height: 72,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Up to nearly all of the slot (it scrolls,
                                  // or shrinks to one row when that is not
                                  // enough); the transcript keeps the rest.
                                  Flexible(flex: 9, child: widget.recovered!),
                                  Expanded(child: transcript),
                                ],
                              ),
                            )
                          : transcript,
                    ),
                    const SizedBox(height: SkSpace.m),
                    if (!editing) ...[
                      Center(
                        child: SkSegmented<int>(
                          semanticLabel: context.l10n.recordProfileLabel,
                          scrollable: true,
                          segments: [
                            for (var i = 0; i < widget.profiles.length; i++)
                              SkSegment(
                                value: i,
                                label: widget.profiles[i].name,
                              ),
                          ],
                          selected: widget.selectedProfileIndex,
                          onChanged: widget.captureState == CaptureState.idle
                              ? widget.onProfileSelected
                              : null,
                        ),
                      ),
                      const SizedBox(height: SkSpace.l),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: _Optional(
                              visible: canCopy,
                              child: SkIconButton(
                                key: const ValueKey('record-copy'),
                                icon: Icons.content_copy_outlined,
                                tooltip: context.l10n.commonCopy,
                                onPressed: canCopy ? _copy : null,
                              ),
                            ),
                          ),
                        ),
                        SkRecordButton(
                          state: switch (widget.captureState) {
                            CaptureState.listening => SkRecordState.listening,
                            CaptureState.processing => SkRecordState.processing,
                            CaptureState.idle =>
                              microphoneBlocked
                                  ? SkRecordState.unavailable
                                  : SkRecordState.idle,
                          },
                          onPressed: _record,
                        ),
                        Expanded(
                          child: Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: _Optional(
                              visible: canDone,
                              child: SkButton.text(
                                key: const ValueKey('record-done'),
                                label: context.l10n.commonDone,
                                onPressed: canDone ? _done : null,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _statusLine(BuildContext context, SmokeTestStatus? status) {
    if (status != null && status.failed) {
      final (String? label, VoidCallback? action) = switch (status.fix) {
        StatusFix.microphone => (
          context.l10n.commonOpenSettings,
          widget.onOpenMicrophoneSettings,
        ),
        StatusFix.providerSettings => (
          context.l10n.commonOpenSettings,
          widget.onOpenSettings,
        ),
        StatusFix.retry => (
          context.l10n.recordTryAgain,
          widget.captureState == CaptureState.idle ? _record : null,
        ),
        StatusFix.none => (null, null),
      };
      return SkStatusLine(
        icon: Icons.error_outline_rounded,
        tone: SkTone.danger,
        text: status.label,
        detail: status.detail,
        actionLabel: label,
        onAction: action,
        actionKey: const ValueKey('record-status-fix'),
      );
    }
    return switch (widget.captureState) {
      CaptureState.listening => SkStatusLine(
        icon: Icons.fiber_manual_record_rounded,
        tone: SkTone.danger,
        text: context.l10n.recordStatusListening,
        // K8: "Offline · on this iPhone, no polish" when the shell says so.
        detail: status?.detail ?? context.l10n.recordStatusListeningDetail,
      ),
      // The record button carries the one indeterminate indicator (DESIGN §4).
      CaptureState.processing => SkStatusLine(
        icon: Icons.hourglass_empty_rounded,
        tone: SkTone.accent,
        text: _phase == LivePhase.processing && _controller.text.isNotEmpty
            ? context.l10n.recordProcessing
            : status?.label ?? context.l10n.recordStatusTranscribing,
        detail: status?.detail,
      ),
      CaptureState.idle when status != null && status.finished => SkStatusLine(
        icon: Icons.check_circle_outline_rounded,
        tone: SkTone.success,
        text: status.label,
        // Timing details are for smoke runs; people get the next step. A new
        // result was published (auto-copy); a saved edit says so itself.
        detail: SmokeTestConfig.enabled
            ? status.detail
            : status.transcript != null
            ? context.l10n.recordResultCopied
            : null,
      ),
      CaptureState.idle => SkStatusLine(
        icon: Icons.mic_none_rounded,
        text: context.l10n.recordStatusReady,
      ),
    };
  }
}

/// A bottom-row action that is only there when it applies: it keeps its
/// space (the record button stays centred) and leaves taps and VoiceOver
/// when hidden.
class _Optional extends StatelessWidget {
  const _Optional({required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: ExcludeSemantics(
        excluding: !visible,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: SkMotion.of(context, SkMotion.fast),
          curve: visible ? SkMotion.enter : SkMotion.exit,
          child: child,
        ),
      ),
    );
  }
}

/// Reports a fixed intrinsic height for the transcript slot, so the page
/// (which sizes itself by its content) lays out as if only the transcript's
/// minimum were there; the Recovered card takes what is left and scrolls.
class _SlotIntrinsicHeight extends SingleChildRenderObjectWidget {
  const _SlotIntrinsicHeight({required this.height, super.child});

  final double height;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSlotIntrinsicHeight(height);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSlotIntrinsicHeight renderObject,
  ) {
    renderObject.height = height;
  }
}

class _RenderSlotIntrinsicHeight extends RenderProxyBox {
  _RenderSlotIntrinsicHeight(this._height);

  double _height;
  set height(double value) {
    if (value == _height) return;
    _height = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicHeight(double width) => _height;

  @override
  double computeMaxIntrinsicHeight(double width) => _height;
}
