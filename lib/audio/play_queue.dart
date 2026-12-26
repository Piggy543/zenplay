import 'dart:math';

import '../library/song.dart';

/// Odlučuje što svira sljedeće. Ne zna ništa o zvuku, pa se lako testira.
class PlayQueue {
  PlayQueue({Random? random}) : _random = random ?? Random();

  final Random _random;
  List<Song> _songs = const [];

  /// Redoslijed sviranja: položaji u [_songs].
  List<int> _order = const [];
  int _position = 0;
  bool _shuffle = false;

  /// Nakon zadnje pjesme kreće ispočetka.
  bool repeat = false;

  /// Glazba staje na kraju trenutne pjesme. Isključi se čim se potroši.
  bool stopAfterCurrent = false;

  /// Zadnja pjesma je odsvirana, pa "sviraj" kreće od početka.
  bool get finished => _finished;
  bool _finished = false;

  int get length => _songs.length;
  Song? get current => _songs.isEmpty ? null : _songs[_order[_position]];

  /// Bez zadanog [index] kreće od prve, a nasumično od bilo koje pjesme.
  void start(List<Song> songs, [int? index]) {
    if (songs.isEmpty) throw ArgumentError.value(songs, 'songs', 'prazno');
    if (index != null) RangeError.checkValidIndex(index, songs);
    _songs = List.unmodifiable(songs);
    _arrange(index ?? (_shuffle ? _random.nextInt(songs.length) : 0));
  }

  /// Zamjenjuje podatke o pjesmi, a redoslijed i mjesto ostaju isti.
  void replace(Song renamed) => _songs = List.unmodifiable([
    for (final song in _songs) song.id == renamed.id ? renamed : song,
  ]);

  bool get shuffle => _shuffle;

  /// Trenutna pjesma ostaje, a mijenja se samo ono što dolazi nakon nje.
  set shuffle(bool value) {
    if (value == _shuffle) return;
    _shuffle = value;
    if (_songs.isNotEmpty) _arrange(_order[_position]);
  }

  /// Prelazi na sljedeću pjesmu; `null` ako je trenutna zadnja.
  Song? next() {
    if (_songs.isEmpty) return null;
    if (_position + 1 < _order.length) {
      _position++;
      _finished = false;
      return current;
    }
    return repeat ? restart() : null;
  }

  Song? previous() {
    if (_position == 0) return null;
    _position--;
    _finished = false;
    return current;
  }

  /// Trenutna pjesma je odsvirana do kraja. `null` znači da glazba staje.
  Song? completed() {
    if (stopAfterCurrent) {
      stopAfterCurrent = false;
      return null;
    }
    final song = next();
    _finished = song == null;
    return song;
  }

  /// Kreće novi krug, nasumično s novim redoslijedom.
  Song? restart() {
    if (_songs.isEmpty) return null;
    var first = 0;
    if (_shuffle && _songs.length > 1) {
      // Ista pjesma ne smije svirati dvaput zaredom.
      final last = _order[_position];
      first = _random.nextInt(_songs.length - 1);
      if (first >= last) first++;
    }
    _arrange(first);
    return current;
  }

  /// Korisnik je premotao pjesmu, pa "sviraj" nastavlja nju.
  void resumeCurrent() => _finished = false;

  void _arrange(int first) {
    _finished = false;
    if (_shuffle) {
      final rest = [
        for (var i = 0; i < _songs.length; i++)
          if (i != first) i,
      ]..shuffle(_random);
      _order = [first, ...rest];
      _position = 0;
    } else {
      _order = [for (var i = 0; i < _songs.length; i++) i];
      _position = first;
    }
  }
}
