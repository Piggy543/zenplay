import 'package:flutter/services.dart';

/// Utišavanje drugih aplikacija na razini Androida.
abstract interface class QuietMode {
  Future<bool> isSupported();
  Future<bool> hasAccess();
  Future<void> openAccessSettings();
  Future<void> setActive(bool active);
}

/// Koristi vlastito pravilo načina "Ne ometaj" (QuietMode.kt).
class DeviceQuietMode implements QuietMode {
  const DeviceQuietMode();

  static const _channel = MethodChannel('hr.zenplay/quiet');

  @override
  Future<bool> isSupported() async {
    try {
      return await _channel.invokeMethod<bool>('isSupported') ?? false;
    } on MissingPluginException {
      // Slušalice su pokrenule sviranje, a ekran još nije otvoren.
      return false;
    }
  }

  @override
  Future<bool> hasAccess() async =>
      await _channel.invokeMethod<bool>('hasAccess') ?? false;

  @override
  Future<void> openAccessSettings() =>
      _channel.invokeMethod('openAccessSettings');

  @override
  Future<void> setActive(bool active) =>
      _channel.invokeMethod('setActive', active);
}
