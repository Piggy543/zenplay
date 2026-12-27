import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final backupFilesProvider = Provider<BackupFiles>(
  (ref) => const DeviceBackupFiles(),
);

/// Datoteka na mjestu koje odabere korisnik.
abstract interface class BackupFiles {
  /// Vraća `false` ako korisnik odustane.
  Future<bool> save(String name, String content);

  /// `null` ako korisnik odustane.
  Future<String?> open();
}

/// Androidov izbornik datoteka (BackupChannel.kt).
class DeviceBackupFiles implements BackupFiles {
  const DeviceBackupFiles();

  static const _channel = MethodChannel('hr.zenplay/backup');

  @override
  Future<bool> save(String name, String content) async {
    final saved = await _channel.invokeMethod<String>('save', {
      'name': name,
      'content': content,
    });
    return saved != null;
  }

  @override
  Future<String?> open() => _channel.invokeMethod<String>('open');
}
