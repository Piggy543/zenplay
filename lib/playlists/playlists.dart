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

  void setStopAfterEach(int id, bool value) =>
      _update(id, (list) => list.copyWith(stopAfterEach: value));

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

  bool isFavorite(Song song) {
    final finder = SongFinder([song]);
    return state.any(
      (list) =>
          list.isFavorites &&
          list.songs.any((saved) => finder.findOnDevice(saved) != null),
    );
  }

  void toggleFavorite(Song song) {
    final finder = SongFinder([song]);
    final remove = isFavorite(song);
    _update(
      favoritesId,
      (list) => list.copyWith(
        songs: remove
            ? [
                for (final saved in list.songs)
                  if (finder.findOnDevice(saved) == null) saved,
              ]
            : [...list.songs, song],
      ),
    );
  }

  /// Vraća playliste iz sigurnosne kopije. Playlista istog naziva se zamijeni,
  /// a ostale ostaju.
  void restore(List<Playlist> saved, List<Song> onDevice) {
    final finder = SongFinder(onDevice);
    // Brojevi iz kopije na drugom mobitelu pripadaju drugim pjesmama. Pjesma
    // koje ondje nema dobije negativan broj, pa se prepoznaje po podacima.
    var missing = state
        .expand((list) => list.songs)
        .fold(0, (lowest, song) => min(lowest, song.id));
    Song resolve(Song song) {
      final unknown = Song.fromMap({...song.toMap(), 'id': --missing});
      final found = finder.findOnDevice(unknown);
      return found?.named(song.title) ?? unknown;
    }

    final lists = [...state];
    for (final list in saved) {
      final songs = list.songs.map(resolve).toList();
      final index = lists.indexWhere(
        (old) => list.isFavorites
            ? old.isFavorites
            : !old.isFavorites && old.name == list.name,
      );
      if (index != -1) {
        lists[index] = lists[index].copyWith(
          songs: songs,
          stopAfterEach: list.stopAfterEach,
        );
      } else if (list.isFavorites) {
        lists.insert(0, list.copyWith(songs: songs));
      } else {
        final id = lists.fold(0, (highest, old) => max(highest, old.id)) + 1;
        lists.add(
          Playlist(
            id: id,
            name: list.name,
            songs: songs,
            stopAfterEach: list.stopAfterEach,
          ),
        );
      }
    }
    _save(lists);
  }

  /// [to] je položaj nakon što je pjesma izvađena s mjesta [from].
  void moveSong(int id, int from, int to) => _update(id, (list) {
    final songs = [...list.songs];
    songs.insert(to, songs.removeAt(from));
    return list.copyWith(songs: songs);
  });

  /// Mijenja redoslijed playlista. Omiljene su uvijek prve i ne broje se.
  void movePlaylist(int from, int to) {
    final own = state.where((list) => !list.isFavorites).toList();
    own.insert(to, own.removeAt(from));
    _save([...state.where((list) => list.isFavorites), ...own]);
  }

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

  /// Datoteka je obrisana. Pjesma ostaje samo ako je među [others], ostalima na
  /// mobitelu, njezina kopija.
  void songDeleted(Song song, List<Song> others) {
    final deleted = SongFinder([song]);
    final remaining = SongFinder(others);
    _save([
      for (final list in state)
        list.copyWith(
          songs: [
            for (final saved in list.songs)
              if (deleted.findOnDevice(saved) == null ||
                  remaining.findOnDevice(saved) != null)
                saved,
          ],
        ),
    ]);
  }

  void _update(int id, Playlist Function(Playlist) change) => _save([
    for (final list in id == favoritesId ? withFavorites(state) : state)
      list.id == id ? change(list) : list,
  ]);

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
