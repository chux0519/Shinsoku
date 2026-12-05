// kb-inline-01 research A (#53 live preview, #54 polished vs raw, #55 insert
// flow + undo): tier-A mockups of the keyboard area, drawn in Flutter at the
// real keyboard size (iPhone 17 portrait: 402 × 226 pt, the height
// `KeyboardViewController.preferredHeight` picks for widths ≥ 400) with a
// strip of a host app above it, light + dark.
//
// These are sketches for a decision, not the keyboard: the real keyboard is
// UIKit (mobile/ios/ShinsokuKeyboard). Material icons stand in for SF Symbols.
// Opt-in, like the host review:
//   cd mobile && SHINSOKU_RESEARCH_RENDER=1 flutter test --no-pub \
//     test/research/kb_inline_mockups_test.dart
// Output: build/ui-review/kb-inline-01/round-01/research-a/<device>/<scene>-<theme>.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shinsoku_mobile/ui/tokens.dart';

import '../host_review/host_fonts.dart';

// Sample dictation (English; CJK renders need the CJK host font, see
// host_fonts.dart).
const _spoken =
    'so um I think we should move the meeting to thursday afternoon '
    'because uh the design review isn\'t ready yet';
const _polished =
    'I think we should move the meeting to Thursday afternoon, because the '
    'design review isn\'t ready yet.';
const _committed =
    'so um I think we should move the meeting to thursday afternoon because';
const _pending = ' uh the design review';
const _longCommitted =
    'okay so for the trip I booked the train on friday morning and the hotel '
    'is near the station, we can check in after three, then on saturday we '
    'could do the museum in the morning and the market in the afternoon, and '
    'sunday is free so maybe';
const _hostBefore = 'Hi Sam, ';

/// A device's keyboard: full width, the width inside the safe area, height.
class _Device {
  const _Device(
    this.width,
    this.height, {
    this.insetL = 0,
    this.insetR = 0,
    this.hingeX,
  });
  final double width;
  final double height;
  final double insetL;
  final double insetR;

  /// Unfolded iPhone Duo: x of the vertical hinge (nothing may cross it, M05).
  final double? hingeX;
}

const _devices = {
  // iPhone 17 portrait: 402 wide → 226 pt keyboard.
  'iphone': _Device(402, 226),
  // iPhone 17 landscape: 874 wide, 62 pt safe area each side, 176 pt keyboard.
  'iphone-landscape': _Device(874, 176, insetL: 62, insetR: 62),
  // iPhone Duo folded (outer display), trailing inset as in host review.
  'duo-outer': _Device(466, 226, insetR: 84),
  // iPhone Duo unfolded, landscape: hinge at the centre (fake, as host review).
  'duo-inner-landscape': _Device(951, 226, insetR: 84, hingeX: 475.5),
};

const _hostHeight = 132.0;

enum _K { raised, accent, danger, dangerOutline }

class _Kb {
  _Kb(this.c);
  final SkColors c;

  static const statusFont = TextStyle(fontSize: 13, height: 1.2);

  Widget key({
    String? title,
    IconData? icon,
    _K style = _K.raised,
    bool dimmed = false,
    bool vertical = true,
    double iconSize = 20,
    String? detail,
  }) {
    final bg = switch (style) {
      _K.raised || _K.dangerOutline => c.raised,
      _K.accent => c.accent,
      _K.danger => c.danger,
    };
    final fg = switch (style) {
      _K.raised => dimmed ? c.textTertiary : c.text,
      _K.dangerOutline => c.danger,
      _K.accent || _K.danger => c.onAccent,
    };
    final titleStyle = TextStyle(
      fontSize: 15,
      fontWeight: style == _K.raised ? FontWeight.w400 : FontWeight.w600,
      color: fg,
    );
    final parts = <Widget>[
      if (icon != null) Icon(icon, size: iconSize, color: fg),
      if (title != null)
        Text(
          title,
          style: titleStyle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      if (detail != null)
        Text(detail, style: TextStyle(fontSize: 12, color: fg), maxLines: 1),
    ];
    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(SkShape.control),
        border: style == _K.dangerOutline
            ? Border.all(color: c.danger, width: 1.5)
            : null,
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: vertical
          ? Column(mainAxisSize: MainAxisSize.min, spacing: 2, children: parts)
          : Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: parts),
    );
  }

  /// A small text button inside the 28 pt status row (hit area extends to 44).
  Widget chip(String label, {IconData? icon, bool accent = false}) {
    final fg = accent ? c.accent : c.text;
    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: accent ? c.accentSubtle : c.raised,
        borderRadius: BorderRadius.circular(SkShape.pill),
      ),
      alignment: Alignment.center,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          if (icon != null) Icon(icon, size: 14, color: fg),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  Widget profile(String name, {bool dimmed = false}) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Text(
          name,
          style: statusFont.copyWith(
            color: dimmed ? c.textTertiary : c.textSecondary,
          ),
        ),
        Icon(
          Icons.unfold_more,
          size: 12,
          color: dimmed ? c.textTertiary : c.textSecondary,
        ),
      ],
    ),
  );

  Widget status({
    Widget? lead,
    IconData? icon,
    Color? tint,
    required String text,
    Color? textColor,
    List<Widget> chips = const [],
    String? profileName = 'Dictation',
    bool profileDimmed = false,
  }) {
    return SizedBox(
      height: 28,
      child: Row(
        spacing: 6,
        children: [
          ?lead,
          if (icon != null)
            Icon(icon, size: 15, color: tint ?? c.textSecondary),
          Flexible(
            child: Text(
              text,
              style: statusFont.copyWith(
                color: textColor ?? tint ?? c.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          ...chips,
          const Spacer(),
          if (profileName != null) profile(profileName, dimmed: profileDimmed),
        ],
      ),
    );
  }

  Widget recDot() => Container(
    width: 8,
    height: 8,
    decoration: BoxDecoration(color: c.danger, shape: BoxShape.circle),
  );

  Widget spinner() => SizedBox(
    width: 13,
    height: 13,
    child: CircularProgressIndicator(
      value: 0.7,
      strokeWidth: 1.6,
      color: c.textSecondary,
    ),
  );

  /// The live-text pane: committed in text colour, pending in tertiary
  /// (DESIGN §7), bottom-aligned so the newest words stay in view; older
  /// lines fade out at the top.
  Widget pane({
    String committed = '',
    String pending = '',
    bool dimmed = false,
    double fontSize = 17,
    Widget? header,
    bool outline = true,
  }) {
    final text = Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: committed,
            style: TextStyle(color: dimmed ? c.textSecondary : c.text),
          ),
          TextSpan(
            text: pending,
            style: TextStyle(color: c.textTertiary),
          ),
        ],
      ),
      style: TextStyle(fontSize: fontSize, height: 1.35),
    );
    return Container(
      decoration: BoxDecoration(
        color: c.raised,
        borderRadius: BorderRadius.circular(SkShape.card),
        border: outline
            ? Border.all(color: c.danger.withValues(alpha: 0.9), width: 1.5)
            : null,
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          ?header,
          Expanded(
            child: ShaderMask(
              shaderCallback: (r) => LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.black, Colors.black],
                stops: const [0, 0.22, 1],
              ).createShader(r),
              blendMode: BlendMode.dstIn,
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.bottomLeft,
                  maxHeight: double.infinity,
                  child: SizedBox(width: double.infinity, child: text),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget segmented(List<String> labels, int selected) => Container(
    height: 28,
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(
      color: c.frame,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: i == selected ? c.accentSubtle : null,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                labels[i],
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: i == selected ? FontWeight.w600 : FontWeight.w400,
                  color: i == selected ? c.accent : c.textSecondary,
                ),
              ),
            ),
          ),
      ],
    ),
  );

  /// Today's main row proportions: Insert · Record (42 %) · Delete.
  Widget mainRow(Widget left, Widget centre, Widget right) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Expanded(flex: 34, child: left),
      Expanded(flex: 42, child: centre),
      Expanded(flex: 24, child: right),
    ],
  );

  Widget insertKey({bool dimmed = false}) =>
      key(title: 'Insert', icon: Icons.input, dimmed: dimmed);
  Widget undoKey() => key(title: 'Undo', icon: Icons.undo);
  Widget recordKey() =>
      key(title: 'Record', icon: Icons.mic, style: _K.accent, iconSize: 24);
  Widget deleteKey() => key(icon: Icons.backspace_outlined);

  Widget editRow() => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Expanded(flex: 70, child: key(title: 'space', vertical: false)),
      Expanded(flex: 30, child: key(title: 'return', vertical: false)),
    ],
  );

  /// Status row, main area, edit row: today's column (DESIGN §6). Landscape
  /// (176 pt) keeps the same rows; the main area shrinks to ~72 pt.
  Widget column({required Widget status, required Widget main, Widget? edit}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 4),
          status,
          const SizedBox(height: 8),
          Expanded(child: main),
          const SizedBox(height: 8),
          SizedBox(height: 48, child: edit ?? editRow()),
          const SizedBox(height: 8),
        ],
      );

  /// While recording (#53 B): the pane takes Insert + Record's place; Stop and
  /// Cancel stack on the right where Delete was.
  /// Landscape (main area ~72 pt): Stop and Cancel side by side instead.
  Widget recordingMain(
    Widget pane, {
    Widget? stop,
    Widget? cancel,
    bool landscape = false,
  }) {
    final stopKey =
        stop ??
        key(
          title: 'Stop',
          icon: Icons.stop_rounded,
          style: _K.danger,
          iconSize: 24,
        );
    final cancelKey =
        cancel ??
        key(
          icon: Icons.close,
          title: landscape ? null : 'Cancel',
          vertical: false,
          iconSize: 16,
        );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Expanded(flex: 72, child: pane),
        Expanded(
          flex: 28,
          child: landscape
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    Expanded(flex: 2, child: stopKey),
                    Expanded(child: cancelKey),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    Expanded(flex: 2, child: stopKey),
                    SizedBox(height: 40, child: cancelKey),
                  ],
                ),
        ),
      ],
    );
  }
}

/// The host app above the keyboard: a plain text field with the caret.
class _Host extends StatelessWidget {
  const _Host({
    required this.dark,
    required this.before,
    this.inserted = '',
    this.marked = '',
    this.markedPending = '',
    this.highlightInserted = false,
  });
  final bool dark;
  final String before;
  final String inserted;
  final String marked;
  final String markedPending;
  static const label = 'Host app (e.g. Notes)';
  final bool highlightInserted;

  @override
  Widget build(BuildContext context) {
    final bg = dark ? const Color(0xFF000000) : const Color(0xFFFFFFFF);
    final fg = dark ? const Color(0xFFF2F2F7) : const Color(0xFF111111);
    final grey = dark ? const Color(0xFF8E8E93) : const Color(0xFF6C6C70);
    final caret = dark ? const Color(0xFFE5B53C) : const Color(0xFFD9A400);
    final c = dark ? SkColors.dark : SkColors.light;
    return Container(
      color: bg,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11, color: grey, letterSpacing: 0.4),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: TextStyle(fontSize: 17, height: 1.35, color: fg),
                children: [
                  TextSpan(text: before),
                  TextSpan(
                    text: inserted,
                    style: highlightInserted
                        ? TextStyle(
                            backgroundColor: c.accent.withValues(alpha: 0.18),
                          )
                        : null,
                  ),
                  if (marked.isNotEmpty || markedPending.isNotEmpty) ...[
                    TextSpan(
                      text: marked,
                      style: TextStyle(
                        decoration: TextDecoration.underline,
                        decorationColor: grey,
                        backgroundColor: grey.withValues(alpha: 0.16),
                      ),
                    ),
                    TextSpan(
                      text: markedPending,
                      style: TextStyle(
                        color: grey,
                        decoration: TextDecoration.underline,
                        decorationColor: grey,
                        backgroundColor: grey.withValues(alpha: 0.16),
                      ),
                    ),
                  ],
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Container(width: 2, height: 20, color: caret),
                  ),
                ],
              ),
              maxLines: 4,
              overflow: TextOverflow.fade,
            ),
          ),
        ],
      ),
    );
  }
}

typedef _Scene = ({Widget host, Widget keyboard});
typedef _SceneBuilder = _Scene Function(_Kb k, bool dark, _Device d);

Widget _hostOf(
  bool dark, {
  String inserted = '',
  String marked = '',
  String pending = '',
  bool highlight = false,
}) => _Host(
  dark: dark,
  before: _hostBefore,
  inserted: inserted,
  marked: marked,
  markedPending: pending,
  highlightInserted: highlight,
);

Widget _paneRecording(_Kb k, {double fontSize = 17}) =>
    k.pane(committed: _committed, pending: _pending, fontSize: fontSize);

_Scene _recordingPane(_Kb k, bool dark, _Device d) {
  final landscape = d.height < 200;
  return (
    host: _hostOf(dark),
    keyboard: k.column(
      status: k.status(
        lead: k.recDot(),
        text: 'Listening · 0:07',
        textColor: k.c.text,
        profileDimmed: true,
      ),
      main: k.recordingMain(
        _paneRecording(k, fontSize: landscape ? 15 : 17),
        landscape: landscape,
      ),
    ),
  );
}

/// Unfolded iPhone Duo: the pane on the leading side of the hinge, the keys on
/// the trailing side; nothing crosses it (M05).
_Scene _recordingPaneHinge(_Kb k, bool dark, _Device d) {
  final hinge = d.hingeX!;
  const gap = 12.0;
  return (
    host: _hostOf(dark),
    keyboard: Stack(
      children: [
        Positioned(
          left: 8,
          width: hinge - gap - 8,
          top: 0,
          bottom: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 4),
              k.status(
                lead: k.recDot(),
                text: 'Listening · 0:07',
                textColor: k.c.text,
                profileName: null,
              ),
              const SizedBox(height: 8),
              Expanded(child: _paneRecording(k)),
              const SizedBox(height: 8),
            ],
          ),
        ),
        Positioned(
          left: hinge + gap,
          right: d.insetR + 8,
          top: 0,
          bottom: 0,
          child: k.column(
            status: k.status(text: '', profileDimmed: true),
            main: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Expanded(
                  flex: 60,
                  child: k.key(
                    title: 'Stop',
                    icon: Icons.stop_rounded,
                    style: _K.danger,
                    iconSize: 24,
                  ),
                ),
                Expanded(
                  flex: 40,
                  child: k.key(icon: Icons.close, title: 'Cancel'),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: hinge - 0.5,
          width: 1,
          top: 0,
          bottom: 0,
          child: ColoredBox(color: k.c.danger.withValues(alpha: 0.5)),
        ),
      ],
    ),
  );
}

_Scene _afterInsert(_Kb k, bool dark, _Device d, {required bool spoken}) => (
  host: _hostOf(
    dark,
    inserted: '${spoken ? _spoken : _polished} ',
    highlight: true,
  ),
  keyboard: k.column(
    status: k.status(
      icon: Icons.check_circle_outline,
      tint: k.c.success,
      text: spoken ? 'As spoken' : 'Inserted',
      chips: [
        spoken
            ? k.chip('Back to Dictation', icon: Icons.auto_fix_high)
            : k.chip('What I said', icon: Icons.record_voice_over_outlined),
      ],
    ),
    main: k.mainRow(k.undoKey(), k.recordKey(), k.deleteKey()),
  ),
);

final Map<String, _SceneBuilder> _scenes = {
  // Today (1.0.0), for reference.
  '00-today-idle': (k, dark, d) => (
    host: _hostOf(dark),
    keyboard: k.column(
      status: k.status(icon: Icons.mic_none, text: 'Ready'),
      main: k.mainRow(k.insertKey(dimmed: true), k.recordKey(), k.deleteKey()),
    ),
  ),
  // #53 A: one line in the status row, tail of the live text.
  '53a-status-line': (k, dark, d) => (
    host: _hostOf(dark),
    keyboard: k.column(
      status: k.status(
        lead: k.recDot(),
        text: '0:07  …thursday afternoon because uh the design review',
        textColor: k.c.text,
        profileName: null,
      ),
      main: k.mainRow(
        k.key(icon: Icons.close, title: 'Cancel'),
        k.key(
          title: 'Stop',
          icon: Icons.stop_rounded,
          style: _K.danger,
          iconSize: 24,
        ),
        k.deleteKey(),
      ),
    ),
  ),
  // #53 B: the pane replaces Insert + Record while recording.
  '53b-pane': _recordingPane,
  '53b-pane-long': (k, dark, d) => (
    host: _hostOf(dark),
    keyboard: k.column(
      status: k.status(
        lead: k.recDot(),
        text: 'Listening · 0:41',
        textColor: k.c.text,
        profileDimmed: true,
      ),
      main: k.recordingMain(
        k.pane(committed: _longCommitted, pending: ' the beach if the'),
      ),
    ),
  ),
  // #53 B after Stop: raw words dimmed while polishing; "As spoken" skips
  // the wait (#54 C).
  '53b-polishing': (k, dark, d) => (
    host: _hostOf(dark),
    keyboard: k.column(
      status: k.status(
        lead: k.spinner(),
        text: 'Polishing…',
        profileDimmed: true,
      ),
      main: k.recordingMain(
        k.pane(committed: _spoken, dimmed: true, outline: false),
        stop: k.key(
          title: 'As spoken',
          icon: Icons.record_voice_over_outlined,
          iconSize: 20,
        ),
      ),
    ),
  ),
  // #53 C: live words as marked text in the host field.
  '53c-marked-text': (k, dark, d) => (
    host: _hostOf(dark, marked: _committed, pending: _pending),
    keyboard: k.column(
      status: k.status(
        lead: k.recDot(),
        text: 'Listening · 0:07',
        textColor: k.c.text,
        profileDimmed: true,
      ),
      main: k.mainRow(
        k.key(icon: Icons.close, title: 'Cancel'),
        k.key(
          title: 'Stop',
          icon: Icons.stop_rounded,
          style: _K.danger,
          iconSize: 24,
        ),
        k.deleteKey(),
      ),
    ),
  ),
  // #54 A / #55 A: inserted at once; Insert turns into Undo while the caret is
  // right after the inserted text; "What I said" swaps in place.
  '54a-inserted': (k, dark, d) => _afterInsert(k, dark, d, spoken: false),
  '54a-as-spoken': (k, dark, d) => _afterInsert(k, dark, d, spoken: true),
  // #54 B: review card with a Polished / As spoken toggle before inserting.
  '54b-review-toggle': (k, dark, d) => (
    host: _hostOf(dark),
    keyboard: k.column(
      status: k.status(
        icon: Icons.check_circle_outline,
        tint: k.c.success,
        text: 'Ready to insert',
      ),
      main: k.recordingMain(
        k.pane(
          committed: _polished,
          outline: false,
          fontSize: 15,
          header: k.segmented(['Polished', 'As spoken'], 0),
        ),
        stop: k.key(title: 'Insert', icon: Icons.input, style: _K.accent),
        cancel: k.key(title: 'Discard', vertical: false),
      ),
    ),
  ),
  // #55 A after Undo: the text is gone from the field, Insert puts it back.
  '55a-undone': (k, dark, d) => (
    host: _hostOf(dark),
    keyboard: k.column(
      status: k.status(icon: Icons.undo, text: 'Removed — Insert puts it back'),
      main: k.mainRow(k.insertKey(), k.recordKey(), k.deleteKey()),
    ),
  ),
  // #55 B: review then insert (no toggle).
  '55b-review': (k, dark, d) => (
    host: _hostOf(dark),
    keyboard: k.column(
      status: k.status(
        icon: Icons.check_circle_outline,
        tint: k.c.success,
        text: 'Ready to insert',
        profileName: 'Review',
      ),
      main: k.recordingMain(
        k.pane(committed: _polished, outline: false),
        stop: k.key(title: 'Insert', icon: Icons.input, style: _K.accent),
        cancel: k.key(title: 'Discard', vertical: false),
      ),
    ),
  ),
  // #55 C: the spoken words go in on Stop; the polished text replaces them
  // when it arrives (if the caret is still there).
  '55c-raw-then-replace': (k, dark, d) => (
    host: _hostOf(dark, inserted: '$_spoken ', highlight: true),
    keyboard: k.column(
      status: k.status(
        lead: k.spinner(),
        text: 'Inserted as spoken · polishing…',
      ),
      main: k.mainRow(k.undoKey(), k.recordKey(), k.deleteKey()),
    ),
  ),
};

/// Which scenes go on which device besides the iPhone.
const _extraDevices = {
  '53b-pane': ['iphone-landscape', 'duo-outer', 'duo-inner-landscape'],
  '54a-inserted': ['duo-outer'],
};

void main() {
  if (Platform.environment['SHINSOKU_RESEARCH_RENDER'] != '1') {
    test(
      'kb-inline-01 mockups (set SHINSOKU_RESEARCH_RENDER=1)',
      () {},
      skip: 'opt-in',
    );
    return;
  }
  final out = Directory(
    Platform.environment['SHINSOKU_RESEARCH_OUT'] ??
        '../build/ui-review/kb-inline-01/round-01/research-a',
  );
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async => loadHostFonts(uiFontPath('en')));

  for (final MapEntry(key: name, value: build) in _scenes.entries) {
    for (final device in ['iphone', ...?_extraDevices[name]]) {
      for (final dark in [true, false]) {
        final theme = dark ? 'dark' : 'light';
        testWidgets('$name $device $theme', (t) async {
          final d = _devices[device]!;
          final k = _Kb(dark ? SkColors.dark : SkColors.light);
          final scene = device == 'duo-inner-landscape' && name == '53b-pane'
              ? _recordingPaneHinge(k, dark, d)
              : build(k, dark, d);
          final size = Size(d.width, _hostHeight + d.height);
          t.view.devicePixelRatio = 1;
          t.view.physicalSize = size;
          final boundary = GlobalKey();
          try {
            await t.pumpWidget(
              RepaintBoundary(
                key: boundary,
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: DefaultTextStyle(
                    style: TextStyle(
                      fontFamily: 'CupertinoSystemText',
                      color: k.c.text,
                    ),
                    child: Column(
                      children: [
                        SizedBox(
                          height: _hostHeight,
                          width: double.infinity,
                          child: scene.host,
                        ),
                        Container(
                          height: d.height,
                          color: k.c.frame,
                          padding: d.hingeX != null
                              ? EdgeInsets.zero
                              : EdgeInsets.only(
                                  left: d.insetL + 8,
                                  right: d.insetR + 8,
                                ),
                          child: scene.keyboard,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
            await t.pump();
            expect(t.takeException(), isNull);
            await t.runAsync(() async {
              final image =
                  await (boundary.currentContext!.findRenderObject()!
                          as RenderRepaintBoundary)
                      .toImage(pixelRatio: 2);
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              image.dispose();
              final dir = Directory('${out.path}/$device');
              await dir.create(recursive: true);
              await File(
                '${dir.path}/$name-$theme.png',
              ).writeAsBytes(bytes!.buffer.asUint8List());
            });
          } finally {
            await t.pumpWidget(const SizedBox.shrink());
            t.view.reset();
          }
        });
      }
    }
  }
}
