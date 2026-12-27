import 'package:flutter/services.dart';

import 'song.dart';

enum MusicPermission {
  granted,
  denied,

  /// Android više ne prikazuje upit; dopuštenje se daje samo u postavkama.
  blocked,
}

abstract interface class SongLibrary {
  Future<bool> hasPermission();
  Future<MusicPermission> requestPermission();
  Future<void> openSettings();
  Future<List<Song>> songs();

  /// Mijenja naziv datoteke. Vraća `false` ako korisnik to ne dopusti, a baca
  /// [PlatformException] s kodom `exists` ako taj naziv već postoji.
  Future<bool> rename(Song song, String name);

  /// Trajno briše datoteku. Vraća `false` ako korisnik to ne dopusti.
  Future<bool> delete(Song song);

  /// Slika albuma, oko [size] piksela široka. `null` ako je pjesma nema.
  Future<Uint8List?> artwork(int songId, {required int size});
}

/// Čita pjesme iz Androidove medijske baze (SongLibraryChannel.kt).
class DeviceSongLibrary implements SongLibrary {
  const DeviceSongLibrary();

  static const _channel = MethodChannel('hr.zenplay/songs');

  @override
  Future<bool> hasPermission() async =>
      await _channel.invokeMethod<bool>('hasPermission') ?? false;

  @override
  Future<MusicPermission> requestPermission() async {
    final name = await _channel.invokeMethod<String>('requestPermission');
    return MusicPermission.values.byName(name!);
  }

  @override
  Future<void> openSettings() => _channel.invokeMethod('openSettings');

  @override
  Future<List<Song>> songs() async {
    final rows = await _channel.invokeListMethod<Map<Object?, Object?>>(
      'songs',
    );
    return [for (final row in rows!) Song.fromMap(row)];
  }

  @override
  Future<bool> rename(Song song, String name) async =>
      await _channel.invokeMethod<bool>('rename', {
        'id': song.id,
        'name': name,
      }) ??
      false;

  @override
  Future<bool> delete(Song song) async =>
      await _channel.invokeMethod<bool>('delete', {'id': song.id}) ?? false;

  @override
  Future<Uint8List?> artwork(int songId, {required int size}) =>
      _channel.invokeMethod<Uint8List>('artwork', {'id': songId, 'size': size});
}
