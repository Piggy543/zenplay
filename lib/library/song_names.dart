import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../playlists/playlists.dart';
import '../providers.dart';
import 'song.dart';
import 'song_order.dart';

final songNamesProvider = NotifierProvider<SongNames, Map<String, String>>(
  SongNames.new,
);

/// Nazivi koje je zadao korisnik.
///
/// Preimenovanje mijenja datoteku, ali ne i naslov zapisan u pjesmi. Android
/// prikazuje upravo taj zapis, pa novi naziv treba pamtiti i ovdje.
class SongNames extends Notifier<Map<String, String>> {
  static const _prefsKey = 'songNames';

  /// Po podacima iz pjesme, jer Android može promijeniti broj datoteke.
  static String _key(Song song) =>
      jsonEncode([song.fileTitle, song.artist, song.duration.inMilliseconds]);

  @override
  Map<String, String> build() {
    final saved = ref.watch(preferencesProvider).getString(_prefsKey);
    if (saved == null) return const {};
    return (jsonDecode(saved) as Map<String, Object?>).cast<String, String>();
  }

  /// Mijenja naziv datoteke i prikazani naziv, svugdje gdje se pjesma nalazi.
  /// Vraća `false` ako korisnik ne dopusti promjenu.
  Future<bool> rename(Song song, String name) async {
    final library = ref.read(songLibraryProvider);
    if (!await library.rename(song, name)) return false;

    // Pjesmi bez zapisanog naslova naslov je naziv datoteke, pa se promijenio.
    final onDevice = await library.songs();
    final fresh = onDevice.where((s) => s.id == song.id).firstOrNull ?? song;
    final names = {...state}..remove(_key(song));
    if (fresh.title != name) names[_key(fresh)] = name;
    _save(names);

    final renamed = fresh.named(name);
    ref.read(playlistsProvider.notifier).replaceSong(song, renamed);
    ref.read(playbackProvider).replaceSong(renamed);
    return true;
  }

  /// Briše datoteku s mobitela, a pjesmu s playlista i iz reda za sviranje.
  /// Vraća `false` ako korisnik ne dopusti brisanje.
  Future<bool> delete(Song song) async {
    final library = ref.read(songLibraryProvider);
    // Na mobitelu može ostati još jedna kopija iste pjesme.
    final others = [
      for (final other in await library.songs())
        if (other.id != song.id) other,
    ];
    if (!await library.delete(song)) return false;

    ref.read(playlistsProvider.notifier).songDeleted(song, others);
    final key = _key(song);
    _save({
      for (final MapEntry(key: saved, :value) in state.entries)
        if (saved != key || others.any((other) => _key(other) == key))
          saved: value,
    });
    await ref.read(playbackProvider).removeSong(song);
    return true;
  }

  /// Dodaje nazive iz sigurnosne kopije.
  void restore(Map<String, String> saved) => _save({...state, ...saved});

  void _save(Map<String, String> names) {
    // I kad je sadržaj isti, nova mapa ponovno učita popis (songsProvider).
    state = names;
    unawaited(
      ref.read(preferencesProvider).setString(_prefsKey, jsonEncode(names)),
    );
  }
}

/// Primjenjuje zadane nazive, a preimenovane pjesme stavlja na novo mjesto u
/// abecednom popisu. Ostale ostaju kako ih je poredao Android.
List<Song> applyNames(List<Song> songs, Map<String, String> names) {
  if (names.isEmpty) return songs;
  final result = <Song>[];
  final renamed = <Song>[];
  for (final song in songs) {
    final name = names[SongNames._key(song)];
    name == null ? result.add(song) : renamed.add(song.named(name));
  }
  for (final song in renamed) {
    final key = sortKey(song.title);
    final next = result.indexWhere((s) => sortKey(s.title).compareTo(key) > 0);
    result.insert(next == -1 ? result.length : next, song);
  }
  return result;
}
