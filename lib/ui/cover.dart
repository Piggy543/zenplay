import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../library/song.dart';
import '../providers.dart';

/// Prijelazi za pjesme bez slike i za playliste, dovoljno tamni za bijeli znak.
List<List<Color>> _gradients(Color pink) => [
  const [Color(0xFF7C5CE0), Color(0xFF3B2F7A)],
  [pink, const Color(0xFF6B3F9E)],
  const [Color(0xFF6E7FB0), Color(0xFF2E3A66)],
  [const Color(0xFF7C5CE0), pink],
  const [Color(0xFF5B6B9A), Color(0xFF4A4478)],
];

/// Slika albuma. Manja je za popise i ostaje u memoriji, da listanje ne treperi.
final _artworkProvider = FutureProvider.autoDispose
    .family<Uint8List?, ({int id, bool large})>((ref, key) {
      if (!key.large) ref.keepAlive();
      return ref
          .watch(songLibraryProvider)
          .artwork(key.id, size: key.large ? 800 : 160);
    }, retry: (_, _) => null);

/// Slika pjesme, a bez nje znak na podlozi u boji koja je uvijek ista.
class SongCover extends ConsumerWidget {
  const SongCover(
    this.song, {
    super.key,
    required this.size,
    this.playing = false,
  });

  final Song song;
  final double size;
  final bool playing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final large = size > 100;
    final image = ref
        .watch(_artworkProvider((id: song.id, large: large)))
        .value;
    return IconCover(
      song.id,
      size: size,
      icon: playing ? Icons.graphic_eq : Icons.music_note,
      image: image,
      showIcon: image == null || playing,
    );
  }
}

class IconCover extends StatelessWidget {
  const IconCover(
    this.colorId, {
    super.key,
    required this.size,
    required this.icon,
    this.image,
    this.showIcon = true,
  });

  final int colorId;
  final double size;
  final IconData icon;
  final Uint8List? image;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    final gradients = _gradients(Theme.of(context).colorScheme.tertiary);
    final colors = gradients[colorId % gradients.length];
    final radius = BorderRadius.circular(size * (size > 100 ? 0.09 : 0.25));
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: radius,
        boxShadow: [
          if (size > 100)
            BoxShadow(
              color: colors.last.withValues(alpha: 0.45),
              blurRadius: 40,
              offset: const Offset(0, 16),
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (image case final image?)
              Image.memory(
                image,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                excludeFromSemantics: true,
                cacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
                    .round(),
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            // Znak se mora vidjeti i na svijetloj slici.
            if (image != null && showIcon)
              const ColoredBox(color: Color(0x73000000)),
            if (showIcon)
              Icon(
                icon,
                color: Colors.white.withValues(alpha: 0.92),
                size: size * 0.46,
              ),
          ],
        ),
      ),
    );
  }
}
