import 'package:material_ui/material_ui.dart';

/// Boje iz plana: tamnoplava i siva podloga, ljubičasta za glavno i navigaciju,
/// roza za ono što upravo svira ili je uključeno. Svaka tema ima jednu rozu.
ThemeData zenTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final background = Color(dark ? 0xFF12172B : 0xFFF5F6FA);
  final card = Color(dark ? 0xFF1E2540 : 0xFFFFFFFF);
  final text = Color(dark ? 0xFFF1F3F9 : 0xFF1B2340);
  final muted = Color(dark ? 0xFFA9B0C3 : 0xFF5B6478);
  final purple = Color(dark ? 0xFFA78BFA : 0xFF6D4BD8);
  final pink = Color(dark ? 0xFFF472B6 : 0xFFC2347F);
  final raised = Color(dark ? 0xFF39415F : 0xFFE3E6EF);
  final onAccent = dark ? background : Colors.white;

  final scheme = ColorScheme.fromSeed(seedColor: purple, brightness: brightness)
      .copyWith(
        primary: purple,
        onPrimary: onAccent,
        tertiary: pink,
        onTertiary: onAccent,
        surface: background,
        onSurface: text,
        onSurfaceVariant: muted,
        surfaceContainerLow: card,
        surfaceContainer: card,
        surfaceContainerHigh: card,
        surfaceContainerHighest: raised,
        // Odabrano: ljubičasta, isto kao gumbi i prekidači.
        secondaryContainer: Color(dark ? 0xFF3A3468 : 0xFFE4DDFB),
        onSecondaryContainer: text,
        outline: muted,
        outlineVariant: raised,
      );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      scrolledUnderElevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: card,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
