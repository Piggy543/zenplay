import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import 'song.dart';

enum SongOrder { title, artist, newest }

final songOrderProvider = NotifierProvider<SongOrderChoice, SongOrder>(
  SongOrderChoice.new,
);

/// Odabrani redoslijed popisa svih pjesama.
class SongOrderChoice extends Notifier<SongOrder> {
  static const _key = 'songOrder';

  @override
  SongOrder build() {
    final saved = ref.watch(preferencesProvider).getString(_key);
    return SongOrder.values.asNameMap()[saved] ?? SongOrder.title;
  }

  void choose(SongOrder order) {
    state = order;
    unawaited(ref.read(preferencesProvider).setString(_key, order.name));
  }
}

/// [byTitle] je već poredan po nazivu, i to ostaje redoslijed unutar istog
/// izvođača ili dana. Pjesme bez izvođača dolaze na kraj.
List<Song> sortSongs(List<Song> byTitle, SongOrder order) {
  if (order == SongOrder.title) return byTitle;
  final artists = {
    if (order == SongOrder.artist)
      for (final song in byTitle) song: sortKey(artistOf(song) ?? '\uFFFF'),
  };
  int compare(Song a, Song b) => order == SongOrder.artist
      ? artists[a]!.compareTo(artists[b]!)
      : b.addedAt.compareTo(a.addedAt);
  final rows = byTitle.indexed.toList()
    ..sort((a, b) {
      final result = compare(a.$2, b.$2);
      return result == 0 ? a.$1.compareTo(b.$1) : result;
    });
  return [for (final (_, song) in rows) song];
}

/// Kao [sortSongs], za pjesme u bilo kojem redoslijedu.
List<Song> arrangeSongs(List<Song> songs, SongOrder order) {
  final keys = {for (final song in songs) song: sortKey(song.title)};
  return sortSongs(
    [...songs]..sort((a, b) => keys[a]!.compareTo(keys[b]!)),
    order,
  );
}

/// Slova s kvačicama dolaze odmah nakon istih slova bez njih.
String sortKey(String text) => text
    .toLowerCase()
    .replaceAll('č', 'c\uFFF0')
    .replaceAll('ć', 'c\uFFF1')
    .replaceAll('đ', 'd\uFFF0')
    .replaceAll('š', 's\uFFF0')
    .replaceAll('ž', 'z\uFFF0');
