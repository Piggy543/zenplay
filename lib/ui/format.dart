import '../l10n/app_localizations.dart';

String formatDuration(Duration duration) {
  String two(int value) => value.toString().padLeft(2, '0');
  final seconds = two(duration.inSeconds % 60);
  if (duration.inHours == 0) return '${duration.inMinutes}:$seconds';
  return '${duration.inHours}:${two(duration.inMinutes % 60)}:$seconds';
}

/// Ukupno trajanje playliste, zaokruženo na minute.
String formatTotal(AppLocalizations l10n, Duration total) {
  final minutes = (total.inSeconds / 60).round();
  return minutes < 60
      ? l10n.totalMinutes(minutes)
      : l10n.totalHours(minutes ~/ 60, minutes % 60);
}
