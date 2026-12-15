import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import 'audio_service.dart';

/// Fade the music out, then close the app (desktop only; does nothing on web).
Future<void> quitGame() async {
  await AudioService.instance.stopMusic();
  await ServicesBinding.instance.exitApplication(ui.AppExitType.required);
}
