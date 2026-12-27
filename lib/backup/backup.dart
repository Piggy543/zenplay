import 'dart:convert';

import '../playlists/playlist.dart';

/// Playliste, omiljene i zadani nazivi pjesama. Same pjesme nisu u kopiji.
class Backup {
  const Backup({required this.playlists, required this.songNames});

  /// Baca [FormatException] ako [text] nije kopija iz ZenPlaya.
  factory Backup.decode(String text) {
    try {
      final map = jsonDecode(text) as Map<String, Object?>;
      if (map['app'] != _app) throw const FormatException('Nije ZenPlay');
      return Backup(
        playlists: [
          for (final playlist in map['playlists']! as List<Object?>)
            Playlist.fromMap(playlist! as Map<String, Object?>),
        ],
        songNames: {
          ...(map['songNames']! as Map<String, Object?>).cast<String, String>(),
        },
      );
    } on FormatException {
      rethrow;
    } on Object catch (error) {
      throw FormatException('Neispravna kopija: $error');
    }
  }

  static const _app = 'zenplay';

  String encode() => jsonEncode({
    'app': _app,
    'version': 1,
    'playlists': [for (final playlist in playlists) playlist.toMap()],
    'songNames': songNames,
  });

  final List<Playlist> playlists;
  final Map<String, String> songNames;
}
