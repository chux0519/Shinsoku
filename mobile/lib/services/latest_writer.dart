import 'dart:async';

/// settings-autosave (invariant S1): one serialized write path, last value
/// wins. Writes never interleave; a value queued while another is being
/// written replaces any older queued value, so storage ends with the latest.
///
/// Each [write] future completes when its value — or a later one that
/// replaced it — is stored, and fails with that write's error.
class LatestWriter<T> {
  LatestWriter(this._write);

  final Future<void> Function(T value) _write;

  late T _next;
  bool _queued = false;
  bool _running = false;
  final List<Completer<void>> _waiting = [];

  /// Whether a newer value waits behind the one being written.
  bool get hasQueued => _queued;

  /// Whether a write is in progress or queued.
  bool get busy => _running || _queued;

  Future<void> write(T value) {
    _next = value;
    _queued = true;
    final done = Completer<void>();
    _waiting.add(done);
    if (!_running) unawaited(_drain());
    return done.future;
  }

  Future<void> _drain() async {
    _running = true;
    while (_queued) {
      final value = _next;
      _queued = false;
      final waiting = List.of(_waiting);
      _waiting.clear();
      try {
        await _write(value);
        for (final w in waiting) {
          w.complete();
        }
      } catch (error, stack) {
        for (final w in waiting) {
          w.completeError(error, stack);
        }
      }
    }
    _running = false;
  }
}
