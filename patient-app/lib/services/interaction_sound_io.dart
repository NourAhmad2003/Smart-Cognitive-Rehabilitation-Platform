import 'package:flutter/services.dart';

Future<void> playInteractionSound() => SystemSound.play(SystemSoundType.click);
