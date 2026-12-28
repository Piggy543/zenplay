import 'dart:math';

import '../library/song.dart';
import 'saved_queue.dart';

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

  /// [stopAfterCurrent] se nakon svake pjesme sam ponovno uključi.
  bool stopAfterEach = false;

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

  /// Pjesme nakon trenutne, redom kojim će svirati.
  List<Song> get upcoming =>
      _songs.isEmpty ? const [] : _inPlayOrder.sublist(_position + 1);

  List<Song> get _inPlayOrder => [for (final index in _order) _songs[index]];

  /// Stavlja pjesmu odmah iza trenutne. Ako je već u redu, premješta je.
  void playNext(Song song) {
    if (current == null || current!.id == song.id) return;
    final playing = current!;
    final before = _inPlayOrder.take(_position);
    _position -= before.where((other) => other.id == song.id).length;
    final order = _inPlayOrder..removeWhere((other) => other.id == song.id);
    final songs = [..._songs]..removeWhere((other) => other.id == song.id);
    _rearrange(
      songs..insert(songs.indexOf(playing) + 1, song),
      order..insert(_position + 1, song),
    );
  }

  /// Položaji se broje od prve sljedeće pjesme.
  void moveUpcoming(int from, int to) {
    final order = _inPlayOrder;
    order.insert(_position + 1 + to, order.removeAt(_position + 1 + from));
    _rearrange(_songs, order);
  }

  void removeUpcoming(int index) {
    final at = _position + 1 + index;
    _rearrange([..._songs]..removeAt(_order[at]), _inPlayOrder..removeAt(at));
  }

  /// Miče pjesmu iz cijelog reda. Umjesto trenutne dolazi sljedeća.
  /// Vraća `false` ako nakon trenutne nema druge, pa glazba treba stati.
  bool remove(int songId) {
    if (_songs.isEmpty) return false;
    final removesCurrent = current!.id == songId;
    final order = _inPlayOrder;
    _position -= order.take(_position).where((s) => s.id == songId).length;
    order.removeWhere((song) => song.id == songId);
    _rearrange([
      for (final song in _songs)
        if (song.id != songId) song,
    ], order);
    if (!removesCurrent) return true;
    _finished = false;
    if (_position < order.length) return true;
    _position = max(0, order.length - 1);
    return repeat && restart() != null;
  }

  Song skipToUpcoming(int index) {
    RangeError.checkValidIndex(_position + 1 + index, _order);
    _position += 1 + index;
    _finished = false;
    return current!;
  }

  /// Redom se svira onako kako je složeno, a nasumično ostaje i popis za
  /// slučaj da se nasumično sviranje isključi.
  void _rearrange(List<Song> songs, List<Song> order) {
    if (!_shuffle) {
      _songs = List.unmodifiable(order);
      _order = [for (var i = 0; i < order.length; i++) i];
      return;
    }
    final places = <Song, List<int>>{};
    for (final (index, song) in songs.indexed) {
      places.putIfAbsent(song, () => []).add(index);
    }
    _songs = List.unmodifiable(songs);
    _order = [for (final song in order) places[song]!.removeAt(0)];
  }

  SavedQueue? save({String? title}) => _songs.isEmpty
      ? null
      : SavedQueue(
          songs: _songs,
          order: _order,
          position: _position,
          finished: _finished,
          title: title,
          stopAfterEach: stopAfterEach,
        );

  void restore(SavedQueue saved) {
    final sorted = [...saved.order]..sort();
    if (saved.songs.isEmpty ||
        sorted.length != saved.songs.length ||
        sorted.indexed.any((entry) => entry.$1 != entry.$2)) {
      throw ArgumentError.value(saved.order, 'order');
    }
    RangeError.checkValidIndex(saved.position, saved.order);
    _songs = List.unmodifiable(saved.songs);
    _order = saved.order;
    _position = saved.position;
    _finished = saved.finished;
  }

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
    final stops = stopAfterCurrent;
    stopAfterCurrent = stopAfterEach;
    if (stops) return null;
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
