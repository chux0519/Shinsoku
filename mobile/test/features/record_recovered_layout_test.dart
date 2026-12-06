import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shinsoku_mobile/features/record/record_view.dart';
import 'package:shinsoku_mobile/features/record/recovered_card.dart';
import 'package:shinsoku_mobile/l10n/l10n.dart';
import 'package:shinsoku_mobile/services/capture_types.dart';
import 'package:shinsoku_mobile/services/recovered_dictations.dart';
import 'package:shinsoku_mobile/services/voice_profiles.dart';
import 'package:shinsoku_mobile/ui/ui.dart';

// kb-inline-01 K4 (coordinator review of #71): the Recovered card never
// pushes the profile picker or the record button off screen — on the
// smallest Record pane (iPhone Duo folded portrait, bottom half), the outer
// display and at 200 % text.

class _NoJournals implements RecoveryJournalSource {
  @override
  Future<List<RecoveredDictation>> list() async => const [];
  @override
  Future<void> remove(String id) async {}
  @override
  Future<Uint8List> audio(RecoveredDictation d) async => Uint8List(0);
}

RecoveredDictations _card(RecoveredPhase phase, {RecoveredPartial? partial}) =>
    RecoveredDictations(
      source: _NoJournals(),
      transcribe: (_, _) async => '',
      makeLatest: (_, _) async {},
      copy: (_) async {},
    )..debugShow(
      [
        for (var i = 0; i < 2; i++)
          RecoveredDictation(
            id: 'example-$i',
            startedAt: DateTime(2026, 12, 4, 10, 42),
            seconds: 35,
            provider: 'soniox',
            paths: const ['/example/a-0.wav'],
            partial: partial,
          ),
      ],
      phase: phase,
      text:
          'Let us move the design review to Thursday afternoon, and send the '
          'updated keyboard screenshots to the team before then.',
      error: const SocketException('example'),
    );

const _panes = <String, (Size, EdgeInsets)>{
  'duo-inner-portrait-fold (bottom pane)': (
    Size(669, 475.5),
    EdgeInsets.only(bottom: 95),
  ),
  'duo-outer': (Size(466, 678), EdgeInsets.zero),
  'iphone': (Size(402, 874), EdgeInsets.only(top: 62, bottom: 34)),
};

void main() {
  for (final pane in _panes.entries) {
    for (final scale in [1.0, 2.0]) {
      for (final (name, recovered) in [
        ('ready', () => _card(RecoveredPhase.ready)),
        (
          'partial',
          () => _card(RecoveredPhase.ready, partial: RecoveredPartial.inserted),
        ),
        ('failed', () => _card(RecoveredPhase.failed)),
        ('copied', () => _card(RecoveredPhase.transcribed)),
      ]) {
        testWidgets('${pane.key} ×$scale $name: picker + record button stay', (
          t,
        ) async {
          final (size, padding) = pane.value;
          t.view.physicalSize = size;
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.reset);
          await t.pumpWidget(
            MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: buildSkTheme(Brightness.dark),
              home: MediaQuery(
                data: MediaQueryData(
                  size: size,
                  padding: padding,
                  textScaler: TextScaler.linear(scale),
                ),
                child: Scaffold(
                  body: RecordView(
                    profiles: defaultVoiceProfiles,
                    selectedProfileIndex: 0,
                    captureState: CaptureState.idle,
                    microphoneAllowed: true,
                    smokeTestStatus: null,
                    onProfileSelected: (_) {},
                    onCapturePressed: () {},
                    recovered: RecoveredCard(recovered: recovered()),
                  ),
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          final screen = Offset.zero & size;
          final button = t.getRect(find.byType(SkRecordButton));
          final picker = t.getRect(find.byType(SkSegmented<int>));
          // Either the full card with every action on screen, or the one-row
          // form whose sheet has them.
          final card = find.byKey(const ValueKey('recovered-card'));
          final row = find.byKey(const ValueKey('recovered-row'));
          expect(
            card.evaluate().length + row.evaluate().length,
            1,
            reason: 'one form of the card',
          );
          if (card.evaluate().isNotEmpty) {
            final discard = t.getRect(
              find.byKey(const ValueKey('recovered-discard')),
            );
            final slot = t.getRect(find.byType(SingleChildScrollView).last);
            expect(
              discard.bottom <= slot.bottom + 0.5,
              isTrue,
              reason: 'actions clipped: discard $discard, slot $slot',
            );
          } else {
            await t.tap(row);
            await t.pumpAndSettle();
            expect(
              find.byKey(const ValueKey('recovered-discard')),
              findsOneWidget,
            );
            await t.tapAt(const Offset(10, 10)); // dismiss the sheet
            await t.pumpAndSettle();
          }
          expect(
            screen.contains(button.topLeft) &&
                button.bottom <= size.height - padding.bottom + 0.5,
            isTrue,
            reason: 'record button $button outside $screen',
          );
          expect(
            picker.top >= 0 && picker.bottom <= button.top,
            isTrue,
            reason: 'picker $picker',
          );
          // The page itself never scrolls because of the card.
          final page = t.state<ScrollableState>(
            find
                .descendant(
                  of: find.byType(RecordView),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          if (scale == 1.0) {
            expect(page.position.maxScrollExtent, 0);
          }
        });
      }
    }
  }

  testWidgets('K4: tapping the transcript hides the card, keeps the field', (
    t,
  ) async {
    t.view.physicalSize = const Size(669, 475.5);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final focus = <bool>[];
    Widget app(double keyboard) => MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildSkTheme(Brightness.dark),
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(669, 475.5),
          viewInsets: EdgeInsets.only(bottom: keyboard),
        ),
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: RecordView(
            profiles: defaultVoiceProfiles,
            selectedProfileIndex: 0,
            captureState: CaptureState.idle,
            microphoneAllowed: true,
            smokeTestStatus: null,
            onProfileSelected: (_) {},
            onCapturePressed: () {},
            recovered: RecoveredCard(recovered: _card(RecoveredPhase.ready)),
          ),
        ),
      ),
    );
    await t.pumpWidget(app(0));
    await t.pumpAndSettle();
    final field = find.byKey(const ValueKey('record-transcript-field'));
    await t.tap(field);
    await t.pump();
    await t.pumpWidget(app(200));
    await t.pumpAndSettle();
    final editable = t.state<EditableTextState>(find.byType(EditableText));
    focus.add(editable.widget.focusNode.hasFocus);
    expect(find.byKey(const ValueKey('recovered-card')), findsNothing);
    await t.enterText(field, 'kept');
    await t.pumpWidget(app(0));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(focus, [true]);
    expect(find.text('kept'), findsOneWidget);
  });
}
