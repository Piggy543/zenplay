import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../library/song.dart';
import '../library/song_names.dart';
import 'name_dialog.dart';

/// Traži novi naziv pa preimenuje pjesmu i njezinu datoteku.
Future<void> renameSong(BuildContext context, WidgetRef ref, Song song) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = AppLocalizations.of(context);
  final names = ref.read(songNamesProvider.notifier);
  final name = await showNameDialog(
    context,
    title: l10n.renameSong,
    initial: song.title,
    maxLength: 120,
  );
  if (name == null || name == song.title) return;

  String message;
  try {
    message = await names.rename(song, name)
        ? l10n.songRenamed
        : l10n.renameDeclined;
  } on PlatformException catch (error) {
    message = switch (error.code) {
      'exists' => l10n.renameExists,
      'unsupported' => l10n.renameUnsupported,
      _ => l10n.renameFailed,
    };
  }
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
