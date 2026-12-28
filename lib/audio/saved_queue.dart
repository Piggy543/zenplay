import '../library/song.dart';

/// Red pjesama u trenutku spremanja, da se sviranje može nastaviti kasnije.
class SavedQueue {
  const SavedQueue({
    required this.songs,
    required this.order,
    required this.position,
    this.finished = false,
    this.title,
    this.stopAfterEach = false,
  });

  final List<Song> songs;

  /// Redoslijed sviranja: položaji u [songs].
  final List<int> order;

  /// Mjesto trenutne pjesme u [order].
  final int position;
  final bool finished;

  /// Naziv playliste; `null` za popis svih pjesama.
  final String? title;

  /// Playlista na kojoj glazba staje nakon svake pjesme.
  final bool stopAfterEach;
}
