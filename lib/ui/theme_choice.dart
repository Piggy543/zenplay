import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers.dart';

final themeChoiceProvider = NotifierProvider<ThemeChoice, ThemeMode>(
  ThemeChoice.new,
);

/// Odabrani izgled; bez odabira prati postavku mobitela.
class ThemeChoice extends Notifier<ThemeMode> {
  static const _key = 'theme';

  @override
  ThemeMode build() {
    final saved = ref.watch(preferencesProvider).getString(_key);
    return ThemeMode.values.asNameMap()[saved] ?? ThemeMode.system;
  }

  void choose(ThemeMode mode) {
    state = mode;
    unawaited(ref.read(preferencesProvider).setString(_key, mode.name));
  }
}
