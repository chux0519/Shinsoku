import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shinsoku_mobile/features/record/recovered_card.dart';
import 'package:shinsoku_mobile/services/recovered_dictations.dart';
import 'package:shinsoku_mobile/services/wav.dart';
import 'package:shinsoku_mobile/ui/theme.dart';

import '../support/l10n.dart';

// kb-inline-01 K4 (KB3): the app side of the recovery journal. A journal is
// deleted only after its text became the latest dictation (Insert) or on
// Discard; failures and Copy keep it.

RecoveredDictation entry(String id, {int minute = 0}) => RecoveredDictation(
  id: id,
  startedAt: DateTime(2026, 12, 5, 10, 42 + minute),
  seconds: 35,
  provider: 'soniox',
  profileId: 'dictation',
  paths: ['/example/$id-0.wav'],
);

class FakeSource implements RecoveryJournalSource {
  FakeSource(this.items);

  List<RecoveredDictation> items;
  final removed = <String>[];
  final log = <String>[];

  @override
  Future<List<RecoveredDictation>> list() async => List.of(items);

  @override
  Future<void> remove(String id) async {
    log.add('remove $id');
    removed.add(id);
    items = items.where((e) => e.id != id).toList();
  }

  @override
  Future<Uint8List> audio(RecoveredDictation d) async =>
      wavPcm16Mono(Uint8List(3200), sampleRate: 16000);
}

class Harness {
  Harness(List<RecoveredDictation> items, {this.answers = const ['Hello.']})
    : source = FakeSource(items) {
    recovered = RecoveredDictations(
      source: source,
      transcribe: (wav, d) async {
        calls += 1;
        final a = answers[(calls - 1).clamp(0, answers.length - 1)];
        if (a == null) throw StateError('offline');
        source.log.add('transcribe ${d.id}');
        return a;
      },
      makeLatest: (text, d) async {
        if (failPublish) throw StateError('publish failed');
        source.log.add('latest $text');
      },
      copy: (text) async => source.log.add('copy $text'),
    );
  }

  final FakeSource source;
  final List<String?> answers;
  late final RecoveredDictations recovered;
  var calls = 0;
  var failPublish = false;
}

void main() {
  group('controller', () {
    test('Insert: transcribe → latest → delete, in that order', () async {
      final h = Harness([entry('a')]);
      await h.recovered.refresh();
      expect(h.recovered.current?.id, 'a');
      await h.recovered.insert();
      expect(h.source.log, ['transcribe a', 'latest Hello.', 'remove a']);
      expect(h.recovered.current, isNull);
    });

    test('a failed transcription keeps the journal; Try again works', () async {
      final h = Harness([entry('a')], answers: [null, 'Second.']);
      await h.recovered.refresh();
      await h.recovered.insert();
      expect(h.recovered.phase, RecoveredPhase.failed);
      expect(h.source.removed, isEmpty);
      await h.recovered.retry();
      expect(h.recovered.phase, RecoveredPhase.transcribed);
      expect(h.recovered.text, 'Second.');
      await h.recovered.insert(); // no second transcription
      expect(h.calls, 2);
      expect(h.source.removed, ['a']);
    });

    test('publishing fails → journal kept', () async {
      final h = Harness([entry('a')])..failPublish = true;
      await h.recovered.refresh();
      await h.recovered.insert();
      expect(h.source.removed, isEmpty);
      expect(h.recovered.phase, RecoveredPhase.failed);
      expect(h.recovered.current?.id, 'a');
    });

    test('Copy keeps the journal and shows the text', () async {
      final h = Harness([entry('a')]);
      await h.recovered.refresh();
      await h.recovered.copyText();
      expect(h.source.log, ['transcribe a', 'copy Hello.']);
      expect(h.source.removed, isEmpty);
      expect(h.recovered.phase, RecoveredPhase.transcribed);
      expect(h.recovered.text, 'Hello.');
    });

    test('empty transcription is a failure, not an empty insert', () async {
      final h = Harness([entry('a')], answers: ['  ']);
      await h.recovered.refresh();
      await h.recovered.insert();
      expect(h.recovered.phase, RecoveredPhase.failed);
      expect(h.source.log, isNot(contains(startsWith('latest'))));
      expect(h.source.removed, isEmpty);
    });

    test('Discard deletes; the next journal shows', () async {
      final h = Harness([entry('b', minute: 1), entry('a')]);
      await h.recovered.refresh();
      expect(h.recovered.more, 1);
      await h.recovered.discard();
      expect(h.source.removed, ['b']);
      expect(h.recovered.current?.id, 'a');
      expect(h.recovered.more, 0);
    });

    test(
      'refresh keeps the state of the same journal, resets for another',
      () async {
        final h = Harness([entry('a')]);
        await h.recovered.refresh();
        await h.recovered.copyText();
        await h.recovered.refresh();
        expect(h.recovered.phase, RecoveredPhase.transcribed);
        h.source.items = [entry('c', minute: 5), entry('a')];
        await h.recovered.refresh();
        expect(h.recovered.current?.id, 'c');
        expect(h.recovered.phase, RecoveredPhase.ready);
        expect(h.recovered.text, isNull);
      },
    );

    test('a second tap while working is ignored (one insert)', () async {
      final h = Harness([entry('a')]);
      await h.recovered.refresh();
      await Future.wait([h.recovered.insert(), h.recovered.insert()]);
      expect(h.source.log.where((l) => l.startsWith('latest')), hasLength(1));
    });
  });

  group('channel data', () {
    test('fromChannel accepts the native shape, rejects malformed', () {
      final d = RecoveredDictation.fromChannel({
        'id': 'x',
        'startedAt': 1000,
        'seconds': 1.5,
        'provider': 'bailian',
        'paths': ['/example/x-0.wav'],
      });
      expect(d?.profileId, isNull);
      expect(d?.seconds, 1.5);
      expect(d?.partial, isNull);
      final p = RecoveredDictation.fromChannel({
        'id': 'x',
        'startedAt': 1000,
        'seconds': 1.5,
        'partial': 'latest',
        'paths': ['/example/x-0.wav'],
      });
      expect(p?.partial, RecoveredPartial.latest);
      expect(RecoveredDictation.fromChannel({'id': 'x'}), isNull);
      expect(
        RecoveredDictation.fromChannel({
          'id': 'x',
          'startedAt': 1,
          'seconds': 1,
          'paths': <String>[],
        }),
        isNull,
      );
      expect(RecoveredDictation.fromChannel('nope'), isNull);
    });

    test('segments join into one WAV, in order', () {
      final a = wavPcm16Mono(
        Uint8List.fromList([1, 0, 2, 0]),
        sampleRate: 16000,
      );
      final b = wavPcm16Mono(Uint8List.fromList([3, 0]), sampleRate: 16000);
      final joined = parseWavPcm16(joinWavPcm16([a, b]));
      expect(joined.sampleRate, 16000);
      expect(joined.pcm, [1, 0, 2, 0, 3, 0]);
      final other = wavPcm16Mono(Uint8List(2), sampleRate: 8000);
      expect(() => joinWavPcm16([a, other]), throwsStateError);
      expect(() => joinWavPcm16([]), throwsStateError);
    });
  });

  group('card', () {
    Future<Harness> pump(
      WidgetTester t,
      Harness h, {
      bool enabled = true,
    }) async {
      await h.recovered.refresh();
      await t.pumpWidget(
        MaterialApp(
          theme: buildSkTheme(Brightness.dark),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: RecoveredCard(recovered: h.recovered, enabled: enabled),
          ),
        ),
      );
      return h;
    }

    testWidgets('nothing to recover → no card', (t) async {
      await pump(t, Harness(const []));
      expect(find.byKey(const ValueKey('recovered-card')), findsNothing);
    });

    testWidgets('ready: Insert · Copy · Discard; Insert delivers', (t) async {
      final h = await pump(t, Harness([entry('a')]));
      expect(
        find.textContaining('Recovered dictation', findRichText: true),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('recovered-insert')), findsOneWidget);
      expect(find.byKey(const ValueKey('recovered-copy')), findsOneWidget);
      expect(find.byKey(const ValueKey('recovered-retry')), findsNothing);
      await t.tap(find.byKey(const ValueKey('recovered-insert')));
      await t.pumpAndSettle();
      expect(h.source.removed, ['a']);
      expect(find.byKey(const ValueKey('recovered-card')), findsNothing);
    });

    testWidgets('failed: Try again · Discard', (t) async {
      final h = await pump(t, Harness([entry('a')], answers: [null]));
      await t.tap(find.byKey(const ValueKey('recovered-copy')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('recovered-retry')), findsOneWidget);
      expect(find.byKey(const ValueKey('recovered-insert')), findsNothing);
      expect(find.textContaining("Couldn't transcribe."), findsOneWidget);
      expect(h.source.removed, isEmpty);
    });

    testWidgets('partial: says so, Try again first, then Insert', (t) async {
      final h = Harness(
        [
          RecoveredDictation(
            id: 'p',
            startedAt: DateTime(2026, 12, 5, 10, 42),
            seconds: 35,
            provider: 'soniox',
            paths: const ['/example/p-0.wav'],
            partial: RecoveredPartial.inserted,
          ),
        ],
        answers: ['The whole thing.'],
      );
      await pump(t, h);
      expect(find.byKey(const ValueKey('recovered-partial')), findsOneWidget);
      expect(find.byKey(const ValueKey('recovered-insert')), findsNothing);
      await t.tap(find.byKey(const ValueKey('recovered-retry')));
      await t.pumpAndSettle();
      expect(find.text('The whole thing.'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('recovered-insert')));
      await t.pumpAndSettle();
      expect(h.source.log, [
        'transcribe p',
        'latest The whole thing.',
        'remove p',
      ]);
    });

    testWidgets('the explanation is behind the info button', (t) async {
      await pump(t, Harness([entry('a')]));
      expect(find.byKey(const ValueKey('recovered-about-text')), findsNothing);
      await t.tap(find.byKey(const ValueKey('recovered-about')));
      await t.pump();
      expect(
        find.byKey(const ValueKey('recovered-about-text')),
        findsOneWidget,
      );
    });

    testWidgets('disabled while recording: taps do nothing', (t) async {
      final h = await pump(t, Harness([entry('a')]), enabled: false);
      await t.tap(find.byKey(const ValueKey('recovered-discard')));
      await t.pumpAndSettle();
      expect(h.source.removed, isEmpty);
    });
  });
}
