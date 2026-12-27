import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../library/song.dart';
import '../providers.dart';
import 'playlist.dart';

final playlistsProvider = NotifierProvider<Playlists, List<Playlist>>(
  Playlists.new,
);

/// Sve playliste. Svaka promjena odmah se sprema na mobitel.
class Playlists extends Notifier<List<Playlist>> {
  static const _key = 'playlists';

  @override
  List<Playlist> build() {
    final saved = ref.watch(preferencesProvider).getString(_key);
    if (saved == null) return const [];
    return [
      for (final map in jsonDecode(saved) as List<Object?>)
        Playlist.fromMap(map! as Map<String, Object?>),
    ];
  }

  int create(String name, {List<Song> songs = const []}) {
    final id = state.fold(0, (highest, list) => max(highest, list.id)) + 1;
    _save([...state, Playlist(id: id, name: name, songs: songs)]);
    return id;
  }

  void rename(int id, String name) =>
      _update(id, (list) => list.copyWith(name: name));

  void delete(int id) => _save([
    for (final list in state)
      if (list.id != id) list,
  ]);

  void setSongs(int id, List<Song> songs) =>
      _update(id, (list) => list.copyWith(songs: songs));

  /// Pjesma se na istoj playlisti nalazi samo jednom.
  void addSong(int id, Song song) => _update(
    id,
    (list) => list.songs.any((saved) => saved.id == song.id)
        ? list
        : list.copyWith(songs: [...list.songs, song]),
  );

  void removeSong(int id, int index) => _update(
    id,
    (list) => list.copyWith(songs: [...list.songs]..removeAt(index)),
  );

  void insertSong(int id, int index, Song song) => _update(
    id,
    (list) => list.copyWith(
      songs: [...list.songs]..insert(min(index, list.songs.length), song),
    ),
  );

  /// [to] je položaj nakon što je pjesma izvađena s mjesta [from].
  void moveSong(int id, int from, int to) => _update(id, (list) {
    final songs = [...list.songs];
    songs.insert(to, songs.removeAt(from));
    return list.copyWith(songs: songs);
  });

  /// Pjesma je preimenovana, pa se na svim playlistama zamjenjuje novom.
  void replaceSong(Song old, Song renamed) {
    final finder = SongFinder([old]);
    _save([
      for (final list in state)
        list.copyWith(
          songs: [
            for (final saved in list.songs)
              finder.findOnDevice(saved) == null ? saved : renamed,
          ],
        ),
    ]);
  }

  void _update(int id, Playlist Function(Playlist) change) =>
      _save([for (final list in state) list.id == id ? change(list) : list]);

  void _save(List<Playlist> playlists) {
    state = playlists;
    unawaited(
      ref
          .read(preferencesProvider)
          .setString(
            _key,
            jsonEncode([for (final list in playlists) list.toMap()]),
          ),
    );
  }
}
