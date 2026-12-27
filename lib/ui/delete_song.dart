import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../library/song.dart';
import '../library/song_names.dart';

/// Briše datoteku s mobitela. Androidov upit ne kaže o kojoj je pjesmi riječ,
/// pa prije njega pita i aplikacija.
Future<void> deleteSong(BuildContext context, WidgetRef ref, Song song) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = AppLocalizations.of(context);
  final names = ref.read(songNamesProvider.notifier);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) {
      final colors = Theme.of(context).colorScheme;
      return AlertDialog(
        title: Text(l10n.deleteSongQuestion(song.title)),
        content: Text(l10n.deleteSongBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.delete),
          ),
        ],
      );
    },
  );
  if (!(confirmed ?? false)) return;

  String message;
  try {
    message = await names.delete(song) ? l10n.songDeleted : l10n.deleteDeclined;
  } on PlatformException catch (error) {
    message = error.code == 'unsupported'
        ? l10n.deleteUnsupported
        : l10n.deleteFailed;
  }
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
