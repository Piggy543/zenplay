import 'package:audio_service/audio_service.dart';
import 'package:flutter/widgets.dart';

import '../l10n/app_localizations.dart';
import 'zen_audio_handler.dart';

/// Pokreće Android servis za sviranje. Smije se pozvati samo jednom.
Future<ZenAudioHandler> startPlayback() async {
  final l10n = lookupAppLocalizations(
    basicLocaleListResolution(
      WidgetsBinding.instance.platformDispatcher.locales,
      AppLocalizations.supportedLocales,
    ),
  );
  final handler = await AudioService.init(
    builder: ZenAudioHandler.new,
    config: AudioServiceConfig(
      androidNotificationChannelId: 'hr.zenplay.playback',
      androidNotificationChannelName: l10n.notificationChannel,
      androidNotificationIcon: 'drawable/ic_notification',
    ),
  );
  await handler.configureSession();
  return handler;
}
