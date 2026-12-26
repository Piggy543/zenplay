import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'quiet_mode.dart';

/// Drugi zvukovi su utišani točno dok glazba svira i dok je opcija uključena.
/// Pauza, poziv, istek timera i kraj playliste ih vraćaju.
class QuietWhilePlaying {
  QuietWhilePlaying(this._mode, this._preferences, this._playing) {
    _playing.addListener(_apply);
  }

  static const _key = 'quietWhilePlaying';

  final QuietMode _mode;
  final SharedPreferencesWithCache _preferences;
  final ValueListenable<bool> _playing;

  final ValueNotifier<bool> _enabled = ValueNotifier(false);
  ValueListenable<bool> get enabled => _enabled;

  bool get supported => _supported;
  bool _supported = false;

  /// Korisnik je uključio opciju i otišao u postavke dati dopuštenje.
  bool _waitingForAccess = false;
  bool _applied = false;

  /// Usklađuje se s dopuštenjem, koje se može promijeniti izvan aplikacije.
  Future<void> refresh() async {
    _supported = await _mode.isSupported();
    final access = _supported && await _mode.hasAccess();
    if (access && _waitingForAccess) await _preferences.setBool(_key, true);
    _waitingForAccess = false;
    _enabled.value = access && (_preferences.getBool(_key) ?? false);
    _apply();
  }

  /// Vraća `false` ako prije toga treba dati dopuštenje.
  Future<bool> setEnabled(bool value) async {
    if (value && !await _mode.hasAccess()) return false;
    await _preferences.setBool(_key, value);
    _enabled.value = value;
    _apply();
    return true;
  }

  Future<void> requestAccess() async {
    _waitingForAccess = true;
    await _mode.openAccessSettings();
  }

  void _apply() {
    final active = _enabled.value && _playing.value;
    if (active == _applied) return;
    _applied = active;
    unawaited(_mode.setActive(active));
  }
}
