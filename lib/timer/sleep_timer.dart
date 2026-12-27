import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  static const _longestFade = Duration(seconds: 10);
  Timer? _fadeTimer;
  Duration _fade = _longestFade;
  double _volume = 1;

  /// Zadnjih sekundi glazba se postupno stišava. Staje u isto vrijeme.
  final ValueNotifier<bool> fadeOut = ValueNotifier(false);

  final ValueNotifier<DateTime?> _deadline = ValueNotifier(null);
  ValueListenable<DateTime?> get deadline => _deadline;

  Duration get remaining {
    final deadline = _deadline.value;
    if (deadline == null) return Duration.zero;
    final left = deadline.difference(_now());
    return left.isNegative ? Duration.zero : left;
  }

  Duration _total = Duration.zero;

  /// Koliko je zadanog vremena prošlo, od 0 do 1.
  double get progress => _deadline.value == null
      ? 0
      : 1 - remaining.inMilliseconds / _total.inMilliseconds;

  void start(Duration duration) {
    _total = duration;
    _set(_now().add(duration));
  }

  void extend(Duration duration) {
    if (_deadline.value == null) return;
    _total += duration;
    _set(_now().add(remaining + duration));
  }

  void cancel() => _set(null);

  void _set(DateTime? deadline) {
    _clear();
    _setVolume(1);
    _deadline.value = deadline;
    if (deadline == null) return;
    _timer = Timer(remaining, _check);
    _fade = remaining < _longestFade ? remaining : _longestFade;
    _fadeTimer = Timer(remaining - _fade, () {
      _fadeTimer = Timer.periodic(
        const Duration(milliseconds: 200),
        (_) => _fadeStep(),
      );
    });
  }

  void _clear() {
    _timer?.cancel();
    _fadeTimer?.cancel();
    _deadline.value = null;
  }

  void _fadeStep() => _setVolume(
    fadeOut.value && !_playback.stopAfterCurrent.value
        ? remaining.inMilliseconds / _fade.inMilliseconds
        : 1,
  );

  void _setVolume(double volume) {
    if (volume == _volume) return;
    _volume = volume;
    unawaited(_playback.setVolume(volume));
  }

  void _check() {
    final deadline = _deadline.value;
    if (deadline == null) return;
    if (remaining > Duration.zero) {
      _timer = Timer(remaining, _check);
      return;
    }
    _clear();
    // "Stani nakon ove pjesme" ima prednost: pjesma svira do kraja.
    if (_playback.isPlaying.value && !_playback.stopAfterCurrent.value) {
      // Glasnoća se vraća tek kad glazba stane, da se na kraju ne začuje.
      unawaited(_playback.pause().whenComplete(() => _setVolume(1)));
    } else {
      _setVolume(1);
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

/// Vraća zadnji odabir postupnog stišavanja i sprema svaku promjenu.
void rememberFadeOut(SleepTimer timer, SharedPreferencesWithCache preferences) {
  timer.fadeOut.value = preferences.getBool('fadeOut') ?? false;
  timer.fadeOut.addListener(
    () => preferences.setBool('fadeOut', timer.fadeOut.value),
  );
}
