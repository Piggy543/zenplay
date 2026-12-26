String formatDuration(Duration duration) {
  String two(int value) => value.toString().padLeft(2, '0');
  final seconds = two(duration.inSeconds % 60);
  if (duration.inHours == 0) return '${duration.inMinutes}:$seconds';
  return '${duration.inHours}:${two(duration.inMinutes % 60)}:$seconds';
}
