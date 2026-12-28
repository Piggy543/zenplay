import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n/app_localizations.dart';
import 'ui/home_screen.dart';
import 'ui/theme.dart';
import 'ui/theme_choice.dart';

/// Za otvaranje ekrana iz widgeta na početnom zaslonu.
final navigatorKey = GlobalKey<NavigatorState>();

class ZenPlayApp extends ConsumerWidget {
  const ZenPlayApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp(
    navigatorKey: navigatorKey,
    onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
    theme: zenTheme(Brightness.light),
    themeMode: ref.watch(themeChoiceProvider),
    darkTheme: zenTheme(Brightness.dark),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: _navigationStyle(Theme.of(context).brightness),
      child: child!,
    ),
    home: const HomeScreen(),
  );
}

/// Aplikacija se crta i ispod Androidovih tipki na dnu, a one su inače uvijek
/// bijele, pa se na svijetloj podlozi ne vide.
SystemUiOverlayStyle _navigationStyle(Brightness theme) => SystemUiOverlayStyle(
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarContrastEnforced: false,
  systemNavigationBarIconBrightness: theme == Brightness.dark
      ? Brightness.light
      : Brightness.dark,
);
