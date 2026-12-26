import 'dart:async';

import 'package:flutter/foundation.dart';

import '../audio/playback.dart';

/// Zaustavlja glazbu u zadano vrijeme.
///
/// Pamti trenutak isteka, a ne preostale sekunde: dok glazba stoji mobitel
/// smije zaspati, a obično odbrojavanje bi tada kasnilo.
class SleepTimer {
  SleepTimer(this._playback, {DateTime Function()? now})
    : _now = now ?? DateTime.now {
    _playback.isPlaying.addListener(_onPlayingChanged);
    _playback.stoppedAfterCurrent.listen((_) => cancel());
  }

  final Playback _playback;
  final DateTime Function() _now;
  Timer? _timer;

  final ValueNotifier<DateTime?> _deadline = ValueNotifier(null);
  ValueListenable<DateTime?> get deadline => _deadline;

  Duration get remaining {
    final deadline = _deadline.value;
    if (deadline == null) return Duration.zero;
    final left = deadline.difference(_now());
    return left.isNegative ? Duration.zero : left;
  }

  void start(Duration duration) => _set(_now().add(duration));

  void extend(Duration duration) {
    if (_deadline.value != null) start(remaining + duration);
  }

  void cancel() => _set(null);

  void _set(DateTime? deadline) {
    _timer?.cancel();
    _deadline.value = deadline;
    if (deadline != null) _timer = Timer(remaining, _check);
  }

  void _check() {
    final deadline = _deadline.value;
    if (deadline == null) return;
    if (remaining > Duration.zero) return _set(deadline);
    cancel();
    // "Stani nakon ove pjesme" ima prednost: pjesma svira do kraja.
    if (_playback.isPlaying.value && !_playback.stopAfterCurrent.value) {
      unawaited(_playback.pause());
    }
  }

  void _onPlayingChanged() {
    // Istekao je dok je glazba stajala, pa ne smije prekinuti novo sviranje.
    if (_playback.isPlaying.value &&
        _deadline.value != null &&
        remaining == Duration.zero) {
      cancel();
    }
  }
}
