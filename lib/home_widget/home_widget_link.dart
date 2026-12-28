import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../audio/playback.dart';
import '../timer/sleep_timer.dart';

/// Veza s widgetom na početnom zaslonu (HomeWidget.kt): šalje mu što svira i
/// izvršava dodire na njegove gumbe.
class HomeWidgetLink {
  HomeWidgetLink(
    this._playback,
    this._timer, {
    required this.onOpenTimer,
    required this.onAttached,
  });

  static const _channel = MethodChannel('hr.zenplay/widget');

  /// Napredak se šalje rijetko, da widget ne troši bateriju.
  static const _progressStep = Duration(seconds: 5);

  /// Nudi dodavanje widgeta; `false` ako to početni zaslon ne podržava.
  static Future<bool> add() async =>
      await _channel.invokeMethod<bool>('add') ?? false;

  final Playback _playback;
  final SleepTimer _timer;
  final VoidCallback onOpenTimer;

  /// Android strana aplikacije spojila se nakon pokretanja.
  final VoidCallback onAttached;

  Duration _position = Duration.zero;
  Duration _sentPosition = Duration.zero;
  bool _scheduled = false;

  void start() {
    _channel.setMethodCallHandler(_onCall);
    Listenable.merge([
      _playback.isPlaying,
      _playback.playingFrom,
      _playback.stopAfterCurrent,
      _playback.stopAfterEach,
      _timer.deadline,
    ]).addListener(_schedule);
    var songId = _playback.currentSong.value?.id;
    _playback.currentSong.addListener(() {
      // Preimenovana pjesma nastavlja svirati s istog mjesta.
      final id = _playback.currentSong.value?.id;
      if (id != songId) _position = Duration.zero;
      songId = id;
      _schedule();
    });
    _playback.position.listen((now) {
      _position = now;
      if ((now - _sentPosition).abs() >= _progressStep) _schedule();
    });
    _schedule();
    _invoke('ready');
  }

  /// Jedan dodir promijeni više stvari odjednom, a šalje se samo jednom.
  void _schedule() {
    if (_scheduled) return;
    _scheduled = true;
    scheduleMicrotask(() {
      _scheduled = false;
      _send();
    });
  }

  void _send() {
    _sentPosition = _position;
    final song = _playback.currentSong.value;
    final total = song?.duration.inMilliseconds ?? 0;
    _invoke('update', {
      'songId': song?.id,
      'title': song?.title,
      'from': _playback.playingFrom.value,
      'playing': _playback.isPlaying.value,
      'stopAfterCurrent': _playback.stopAfterCurrent.value,
      'stopAfterEach': _playback.stopAfterEach.value,
      'progress': total == 0
          ? 0
          : (_position.inMilliseconds * 1000 ~/ total).clamp(0, 1000),
      'timerMs': _timer.deadline.value == null
          ? null
          : _timer.remaining.inMilliseconds,
    });
  }

  void _invoke(String method, [Object? arguments]) => unawaited(
    _channel.invokeMethod<void>(method, arguments).catchError((Object error) {
      // Widget je dodatak: bez njega sviranje mora raditi kao i dosad.
      debugPrint('Widget nije dostupan: $error');
    }),
  );

  Future<void> _onCall(MethodCall call) async {
    switch (call.method) {
      case 'attached':
        onAttached();
        _invoke('ready');
        _schedule();
      case 'toggle':
        await (_playback.isPlaying.value
            ? _playback.pause()
            : _playback.play());
      case 'next':
        await _playback.skipToNext();
      case 'previous':
        await _playback.skipToPrevious();
      case 'stopOn':
        _playback.setStopAfterCurrent(true);
      case 'stopOff':
        _playback.setStopAfterCurrent(false);
      case 'playOnlyThis':
        _playback.setStopAfterCurrent(true);
        // Nakon odsvirane playliste "sviraj" bi krenulo od prve pjesme.
        if (_playback.queueState?.finished ?? false) {
          await _playback.seek(Duration.zero);
        }
        await _playback.play();
      case 'openTimer':
        onOpenTimer();
      default:
        throw MissingPluginException(call.method);
    }
  }
}
