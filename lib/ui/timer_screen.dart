import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../providers.dart';
import '../timer/minutes.dart';
import 'format.dart';
import 'illustrations.dart';

const _routeName = 'timer';

Future<void> openTimer(BuildContext context) =>
    _openTimer(Navigator.of(context));

Future<void> _openTimer(NavigatorState navigator) => navigator.push(
  MaterialPageRoute<void>(
    settings: const RouteSettings(name: _routeName),
    builder: (_) => const TimerScreen(),
  ),
);

/// Otvara timer iz widgeta, ako već nije otvoren.
void showTimer(NavigatorState navigator) {
  var open = false;
  navigator.popUntil((route) {
    open = route.settings.name == _routeName;
    return true;
  });
  if (!open) unawaited(_openTimer(navigator));
}

class TimerScreen extends ConsumerStatefulWidget {
  const TimerScreen({super.key});

  @override
  ConsumerState<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends ConsumerState<TimerScreen> {
  static const _quick = [5, 10, 15, 30, 45, 60];

  final _minutes = TextEditingController();

  @override
  void dispose() {
    _minutes.dispose();
    super.dispose();
  }

  void _start(Duration duration) {
    ref.read(sleepTimerProvider).start(duration);
    _minutes.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = Theme.of(context).textTheme.titleSmall;
    final playback = ref.watch(playbackProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.timer)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          children: [
            const _Running(),
            ValueListenableBuilder(
              valueListenable: playback.stopAfterCurrent,
              builder: (context, value, _) => value
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(l10n.timerSongWins),
                    )
                  : const SizedBox.shrink(),
            ),
            Text(l10n.timerQuick, style: label),
            const SizedBox(height: 8),
            GridView(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisExtent: 52,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final minutes in _quick)
                  FilledButton.tonal(
                    onPressed: () => _start(Duration(minutes: minutes)),
                    child: Text('$minutes'),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Text(l10n.timerExact, style: label),
            const SizedBox(height: 8),
            ValueListenableBuilder(
              valueListenable: _minutes,
              builder: (context, value, _) {
                final duration = parseMinutes(value.text);
                final empty = value.text.trim().isEmpty;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _minutes,
                      // Gumb za pokretanje ostaje vidljiv iznad tipkovnice.
                      scrollPadding: const EdgeInsets.only(bottom: 160),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        hintText: l10n.timerHint,
                        suffixText: l10n.timerMinutes,
                        helperText: duration == null
                            ? ' '
                            : l10n.timerEquals(
                                duration.inMinutes,
                                duration.inSeconds % 60,
                              ),
                        errorText: duration == null && !empty
                            ? l10n.timerInvalid
                            : null,
                      ),
                      onSubmitted: (_) {
                        if (duration != null) _start(duration);
                      },
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: duration == null
                          ? null
                          : () => _start(duration),
                      child: Text(l10n.timerStart),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Mjesec nad morem. Dok timer radi, tone prema isteku, a ispod su preostalo
/// vrijeme, produženje i poništavanje.
class _Running extends ConsumerWidget {
  const _Running();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final timer = ref.watch(sleepTimerProvider);
    return TimerCountdown(
      builder: (context, remaining) {
        return Container(
          margin: const EdgeInsets.only(bottom: 24),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              NightSea(progress: timer.progress),
              if (remaining != null) ...[
                const SizedBox(height: 16),
                Text(l10n.timerStopsIn),
                Text(
                  remaining,
                  style: theme.textTheme.displayMedium?.copyWith(
                    color: theme.colorScheme.tertiary,
                  ),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: () => timer.extend(const Duration(minutes: 5)),
                      child: Text(l10n.timerExtend),
                    ),
                    TextButton(
                      onPressed: timer.cancel,
                      child: Text(l10n.timerCancel),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Svake sekunde daje preostalo vrijeme, npr. "3:12", ili `null` bez timera.
class TimerCountdown extends ConsumerStatefulWidget {
  const TimerCountdown({super.key, required this.builder});

  final Widget Function(BuildContext context, String? remaining) builder;

  @override
  ConsumerState<TimerCountdown> createState() => _TimerCountdownState();
}

class _TimerCountdownState extends ConsumerState<TimerCountdown> {
  late final _timer = ref.read(sleepTimerProvider);
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _timer.deadline.addListener(_restart);
    _schedule();
  }

  @override
  void dispose() {
    _timer.deadline.removeListener(_restart);
    _tick?.cancel();
    super.dispose();
  }

  void _restart() => setState(_schedule);

  void _schedule() {
    _tick?.cancel();
    _tick = _timer.deadline.value == null
        ? null
        : Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  Widget build(BuildContext context) => widget.builder(
    context,
    _timer.deadline.value == null
        ? null
        // Zaokruženo naviše, pa odbrojavanje završi na 0:01, a ne na 0:00.
        : formatDuration(
            Duration(seconds: (_timer.remaining.inMilliseconds / 1000).ceil()),
          ),
  );
}
