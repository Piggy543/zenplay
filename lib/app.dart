import 'package:material_ui/material_ui.dart';

import 'l10n/app_localizations.dart';
import 'ui/home_screen.dart';
import 'ui/theme.dart';

class ZenPlayApp extends StatelessWidget {
  const ZenPlayApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
    theme: zenTheme(Brightness.light),
    darkTheme: zenTheme(Brightness.dark),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: const HomeScreen(),
  );
}
