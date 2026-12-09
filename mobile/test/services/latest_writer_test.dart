// settings-autosave S1: one serialized write path, last value wins.
import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shinsoku_mobile/services/latest_writer.dart';

void main() {
  test(
    'writes never interleave; queued values collapse to the latest',
    () async {
      final started = <int>[];
      final gates = <Completer<void>>[];
      var running = 0;
      final writer = LatestWriter<int>((v) async {
        running++;
        expect(running, 1, reason: 'no interleaved writes');
        started.add(v);
        final gate = Completer<void>();
        gates.add(gate);
        await gate.future;
        running--;
      });

      final a = writer.write(1);
      final b = writer.write(2);
      final c = writer.write(3);
      await Future<void>.delayed(Duration.zero);
      expect(started, [1]);
      expect(writer.hasQueued, isTrue);
      gates.removeAt(0).complete();
      await a;
      await Future<void>.delayed(Duration.zero);
      expect(started, [1, 3], reason: '2 was replaced by 3 before it started');
      gates.removeAt(0).complete();
      await Future.wait([b, c]);
      expect(writer.busy, isFalse);
    },
  );

  test(
    'a failed write fails its callers; the next value is still written',
    () async {
      final written = <int>[];
      final gate = Completer<void>();
      final writer = LatestWriter<int>((v) async {
        if (v == 1) {
          await gate.future;
          throw StateError('keychain');
        }
        written.add(v);
      });
      final a = writer.write(1);
      final b = writer.write(2);
      gate.complete();
      await expectLater(a, throwsStateError);
      await b;
      expect(written, [2]);
    },
  );

  // Model check (tool/model_check.py pattern): random bursts of writes with
  // random store delays and failures. Invariants: never two writes at once;
  // values are written in the order given; when the last write succeeds the
  // store holds the last value given; every caller's future settles.
  test('model: random writes, delays and failures (S1)', () async {
    for (var seed = 0; seed < 200; seed++) {
      final rng = Random(seed);
      String? store;
      var running = 0;
      final order = <int>[];
      final writer = LatestWriter<int>((v) async {
        running++;
        expect(running, 1, reason: 'seed $seed: interleaved');
        if (order.isNotEmpty) {
          expect(v, greaterThan(order.last), reason: 'seed $seed: order');
        }
        order.add(v);
        for (var i = rng.nextInt(3); i > 0; i--) {
          await Future<void>.delayed(Duration.zero);
        }
        running--;
        if (rng.nextInt(5) == 0) throw StateError('fail');
        store = '$v';
      });
      final futures = <Future<void>>[];
      var lastFailed = false;
      final n = 1 + rng.nextInt(12);
      for (var v = 1; v <= n; v++) {
        futures.add(
          writer
              .write(v)
              .then(
                (_) => v == n ? lastFailed = false : null,
                onError: (Object _) => v == n ? lastFailed = true : null,
              ),
        );
        for (var i = rng.nextInt(3); i > 0; i--) {
          await Future<void>.delayed(Duration.zero);
        }
      }
      await Future.wait(futures);
      expect(writer.busy, isFalse, reason: 'seed $seed');
      expect(order.last, n, reason: 'seed $seed: last value written');
      if (!lastFailed) expect(store, '$n', reason: 'seed $seed');
    }
  });
}
