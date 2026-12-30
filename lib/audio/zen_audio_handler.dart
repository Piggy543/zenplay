import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../library/song.dart';
import 'play_queue.dart';
import 'playback.dart';
import 'saved_queue.dart';

/// Povezuje player, red pjesama i kontrole u obavijesti.
///
/// Player uvijek ima učitanu samo jednu pjesmu. Kad bi imao cijeli popis, sam
/// bi prešao na sljedeću prije nego što ga stignemo zaustaviti, pa bi se njezin
/// početak čuo i uz uključeno "Stani nakon ove pjesme".
class ZenAudioHandler extends BaseAudioHandler implements Playback {
  ZenAudioHandler() {
    _player.playbackEventStream.listen(
      (_) => _broadcastState(),
      onError: (Object error) => debugPrint('Greška pri sviranju: $error'),
    );
    // Datoteka je nestala usred pjesme: player bi inače ostao "svirati" tišinu.
    _player.errorStream.listen((_) {
      if (_loading == 0) unawaited(_player.pause());
    });
    _player.playingStream.listen((playing) {
      isPlaying.value = playing;
      _broadcastState();
    });
    _player.processingStateStream
        .where((state) => state == ProcessingState.completed)
        .listen((_) => _onCompleted());
  }

  // Player se sam pauzira pri pozivu i odspajanju slušalica.
  final _player = AudioPlayer();
  final _queue = PlayQueue();

  /// Broj učitavanja u tijeku. Greške pri učitavanju rješava [_load].
  int _loading = 0;

  /// Zadnje zatraženo učitavanje. Starija tada odustaju.
  int _request = 0;
  Future<bool>? _lastLoad;
  static const _longestLoad = Duration(seconds: 5);

  @override
  final ValueNotifier<Song?> currentSong = ValueNotifier<Song?>(null);
  @override
  final ValueNotifier<bool> isPlaying = ValueNotifier<bool>(false);
  @override
  final ValueNotifier<bool> stopAfterCurrent = ValueNotifier<bool>(false);
  @override
  final ValueNotifier<bool> stopAfterEach = ValueNotifier(false);
  @override
  final ValueNotifier<String?> playingFrom = ValueNotifier(null);
  @override
  final ValueNotifier<bool> shuffle = ValueNotifier(false);
  @override
  final ValueNotifier<bool> repeat = ValueNotifier(false);
  @override
  Stream<void> get stoppedAfterCurrent => _stoppedAfterCurrent.stream;
  final _stoppedAfterCurrent = StreamController<void>.broadcast();
  @override
  Stream<Duration> get position => _player.positionStream;

  Future<void> configureSession() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
  }

  @override
  Future<void> playSongs(
    List<Song> songs, {
    int? index,
    String? title,
    bool stopAfterEach = false,
  }) async {
    _queue.start(songs, index);
    playingFrom.value = title;
    setStopAfterEach(stopAfterEach);
    if (await _load(_queue.current!)) await play();
  }

  @override
  SavedQueue? get queueState => _queue.save(title: playingFrom.value);

  @override
  Future<void> restore(SavedQueue queue, Duration at) async {
    _queue.restore(queue);
    playingFrom.value = queue.title;
    setStopAfterEach(queue.stopAfterEach);
    await _load(_queue.current!, at: at);
  }

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  @override
  void replaceSong(Song renamed) {
    _queue.replace(renamed);
    _refreshUpcoming();
    if (currentSong.value?.id == renamed.id) _show(renamed);
  }

  @override
  Future<void> removeSong(Song song) async {
    final playedNow = _queue.current?.id == song.id;
    final hasNext = _queue.remove(song.id);
    _refreshUpcoming();
    if (!playedNow) return;
    final next = _queue.current;
    if (next == null) {
      currentSong.value = null;
      playingFrom.value = null;
      mediaItem.add(null);
      await stop();
      return;
    }
    if (!hasNext) await _player.pause();
    await _load(next);
  }

  @override
  final ValueNotifier<List<Song>> upcoming = ValueNotifier(const []);

  void _refreshUpcoming() => upcoming.value = _queue.upcoming;

  @override
  Future<void> playNext(Song song) async {
    if (_queue.current == null) return playSongs([song]);
    final finished = _queue.finished;
    _queue.playNext(song);
    _refreshUpcoming();
    // Sve je odsvirano, pa pjesma čeka na sljedeći "sviraj".
    if (finished && _queue.current!.id != song.id) await skipToNext();
  }

  @override
  void moveUpcoming(int from, int to) {
    _queue.moveUpcoming(from, to);
    _refreshUpcoming();
  }

  @override
  void removeUpcoming(int index) {
    _queue.removeUpcoming(index);
    _refreshUpcoming();
  }

  @override
  Future<void> skipToUpcoming(int index) async {
    if (await _load(_queue.skipToUpcoming(index))) await play();
  }

  @override
  Future<void> play() async {
    if (_queue.current == null) return;
    if (_queue.finished) {
      if (!await _load(_queue.restart()!)) return;
    } else {
      await _lastLoad?.timeout(_longestLoad, onTimeout: () => false);
      // Player je ugašen ili je zapeo. just_audio bi pokazao da svira, a zvuka
      // ne bi bilo, pa se pjesma učita ponovno.
      final state = _player.processingState;
      if (state != ProcessingState.ready) {
        final song = _queue.current;
        final at = state == ProcessingState.completed ? null : _player.position;
        if (song == null || !await _load(song, at: at, resuming: true)) return;
      }
    }
    // just_audio završi ovaj Future tek kad sviranje stane.
    unawaited(_player.play());
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) {
    _queue.resumeCurrent();
    return _player.seek(position);
  }

  @override
  Future<void> skipToNext() async {
    final song = _queue.next();
    if (song != null) await _load(song);
  }

  @override
  Future<void> skipToPrevious() async {
    final song = _player.position > const Duration(seconds: 3)
        ? null
        : _queue.previous();
    if (song == null) {
      await _player.seek(Duration.zero);
    } else {
      await _load(song);
    }
  }

  @override
  void setStopAfterCurrent(bool value) {
    _queue.stopAfterCurrent = value;
    stopAfterCurrent.value = value;
  }

  @override
  void setStopAfterEach(bool value) {
    if (value == stopAfterEach.value) return;
    _queue.stopAfterEach = value;
    stopAfterEach.value = value;
    setStopAfterCurrent(value);
  }

  @override
  void setShuffle(bool value) {
    _queue.shuffle = value;
    _refreshUpcoming();
    shuffle.value = value;
  }

  @override
  void setRepeat(bool value) {
    _queue.repeat = value;
    repeat.value = value;
  }

  @override
  Future<void> stop() async {
    _request++;
    await _player.stop();
    await super.stop();
  }

  @override
  Future<void> onTaskRemoved() async {
    if (!_player.playing) await stop();
  }

  Future<void> _onCompleted() async {
    final stopping = _queue.stopAfterCurrent;
    final next = _queue.completed();
    stopAfterCurrent.value = _queue.stopAfterCurrent;
    if (stopping) _stoppedAfterCurrent.add(null);
    if (next == null) {
      await _rewindAndPause();
    } else {
      // Player i dalje "svira", pa nova pjesma krene čim se učita.
      await _load(next);
    }
  }

  Future<void> _rewindAndPause() async {
    await _player.pause();
    await _player.seek(Duration.zero);
  }

  /// Učitava pjesmu, a datoteke koje se ne mogu otvoriti preskače.
  /// Vraća `false` ako nema što svirati ili je u međuvremenu odabrana druga.
  /// Uz [resuming] ostaje ono što je za tu pjesmu već odabrano.
  Future<bool> _load(Song song, {Duration? at, bool resuming = false}) {
    if (_queue.stopAfterEach && !resuming) setStopAfterCurrent(true);
    _show(song);
    return _lastLoad = _loadInTurn(++_request, _lastLoad, song, at);
  }

  /// Čeka prethodno učitavanje: ako se just_audio prekine dok se player tek
  /// pali, ostane trajno zaglavljen i do gašenja aplikacije nema zvuka.
  Future<bool> _loadInTurn(
    int request,
    Future<bool>? previous,
    Song song,
    Duration? at,
  ) async {
    await previous?.timeout(
      _longestLoad,
      onTimeout: () async {
        await _player.stop();
        return false;
      },
    );
    Song? candidate = song;
    // Uz ponavljanje red nema kraja, pa se svaka pjesma pokuša samo jednom.
    for (var tries = 0; candidate != null && tries < _queue.length; tries++) {
      if (request != _request) return false;
      if (tries > 0) _show(candidate);
      _loading++;
      try {
        await _open(request, candidate, tries == 0 ? at : null);
        return request == _request;
      } on PlayerInterruptedException {
        return false;
      } on PlayerException catch (error) {
        debugPrint('Preskačem ${candidate.uri}: $error');
        // Korisnik je dok se čekalo odabrao nešto drugo.
        if (request != _request || _queue.current?.id != candidate.id) {
          return false;
        }
        candidate = _queue.next();
      } finally {
        _loading--;
      }
    }
    await _player.pause();
    return false;
  }

  Future<void> _open(int request, Song song, Duration? at) async {
    Future<void> open() =>
        _player.setAudioSource(AudioSource.uri(song.uri), initialPosition: at);
    try {
      await open();
    } on PlayerInterruptedException {
      if (request != _request) rethrow;
      // Nitko nije tražio prekid, dakle player je zapeo. Gašenje ga oporavi.
      debugPrint('Player je zapeo, pokrećem ga ponovno');
      final playing = _player.playing;
      await _player.stop();
      if (request != _request) rethrow;
      await open();
      if (playing) unawaited(_player.play());
    }
  }

  void _show(Song song) {
    _refreshUpcoming();
    currentSong.value = song;
    mediaItem.add(
      MediaItem(
        id: song.uri.toString(),
        title: song.title,
        artist: song.artist,
        album: song.album,
        duration: song.duration,
        // Slika albuma u obavijesti i na zaključanom ekranu.
        artUri: song.uri.isScheme('content') ? song.uri : null,
        extras: const {'loadThumbnailUri': 'true'},
      ),
    );
  }

  void _broadcastState() {
    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          if (_player.playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
        ],
        androidCompactActionIndices: const [0, 1, 2],
        systemActions: const {MediaAction.seek},
        processingState: switch (_player.processingState) {
          ProcessingState.idle => AudioProcessingState.idle,
          ProcessingState.loading => AudioProcessingState.loading,
          ProcessingState.buffering => AudioProcessingState.buffering,
          ProcessingState.ready => AudioProcessingState.ready,
          ProcessingState.completed => AudioProcessingState.completed,
        },
        playing: _player.playing,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
      ),
    );
  }
}
