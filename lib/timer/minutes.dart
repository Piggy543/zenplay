const longestTimer = Duration(hours: 24);

/// Čita minute upisane sa zarezom ili točkom: "3,5" je 3 min 30 s.
/// `null` ako unos nije broj, manji je od sekunde ili dulji od 24 sata.
Duration? parseMinutes(String input) {
  final text = input.trim().replaceAll(',', '.');
  if (!RegExp(r'^(\d+\.?\d*|\.\d+)$').hasMatch(text)) return null;
  final seconds = double.parse(text) * 60;
  if (seconds > longestTimer.inSeconds) return null;
  final duration = Duration(seconds: seconds.round());
  return duration == Duration.zero ? null : duration;
}
