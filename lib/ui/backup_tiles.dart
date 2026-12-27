import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../backup/backup.dart';
import '../backup/backup_files.dart';
import '../l10n/app_localizations.dart';
import '../library/song.dart';
import '../library/song_library.dart';
import '../library/song_names.dart';
import '../playlists/playlists.dart';
import '../providers.dart';

/// Spremanje playlista u datoteku i vraćanje iz nje.
class BackupTiles extends ConsumerWidget {
  const BackupTiles({super.key});

  Future<String?> _save(AppLocalizations l10n, WidgetRef ref) async {
    final backup = Backup(
      playlists: ref.read(playlistsProvider),
      songNames: ref.read(songNamesProvider),
    );
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final saved = await ref
        .read(backupFilesProvider)
        .save('ZenPlay $today.json', backup.encode());
    return saved ? l10n.backupSaved : null;
  }

  Future<String?> _restore(
    BuildContext context,
    AppLocalizations l10n,
    WidgetRef ref,
  ) async {
    final names = ref.read(songNamesProvider.notifier);
    final playlists = ref.read(playlistsProvider.notifier);
    final text = await ref.read(backupFilesProvider).open();
    if (text == null || !context.mounted) return null;
    final backup = Backup.decode(text);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.restoreQuestion),
        content: Text(l10n.restoreBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.restore),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false) || !context.mounted) return null;

    var onDevice = const <Song>[];
    if (await ref.read(permissionProvider.future) == MusicPermission.granted) {
      onDevice = await ref.read(songLibraryProvider).songs();
    }
    names.restore(backup.songNames);
    playlists.restore(backup.playlists, onDevice);
    return l10n.backupRestored;
  }

  /// Prikazuje ishod; `null` znači da je korisnik odustao.
  Future<void> _run(
    BuildContext context,
    Future<String?> Function() action,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    String? message;
    try {
      message = await action();
    } on FormatException {
      message = l10n.backupInvalid;
    } on PlatformException {
      message = l10n.backupFailed;
    }
    if (message == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.save_alt),
          title: Text(l10n.backupSave),
          subtitle: Text(l10n.backupSaveBody),
          onTap: () => _run(context, () => _save(l10n, ref)),
        ),
        ListTile(
          leading: const Icon(Icons.settings_backup_restore),
          title: Text(l10n.backupRestore),
          subtitle: Text(l10n.backupRestoreBody),
          onTap: () => _run(context, () => _restore(context, l10n, ref)),
        ),
      ],
    );
  }
}
