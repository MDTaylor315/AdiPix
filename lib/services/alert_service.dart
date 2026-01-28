import 'package:audioplayers/audioplayers.dart';
import 'package:vibration/vibration.dart';

class AlertService {
  static final AudioPlayer _player = AudioPlayer();

  static Future<void> playAlert({bool isSuccess = true}) async {
    // 1. Iniciar Vibración (Funciona en ambos modos)
    if (await Vibration.hasVibrator() ?? false) {
      Vibration.vibrate(duration: 1000, amplitude: 255); // Fuerte
    }

    // 2. Configurar y reproducir sonido
    // El modo 'system' o 'notification' respeta el interruptor físico de silencio
    await _player.setAudioContext(AudioContext(
      android: AudioContextAndroid(
        usageType: AndroidUsageType.notification,
        contentType: AndroidContentType.sonification,
        audioFocus: AndroidAudioFocus.gainTransient,
      ),
    ));
    if (isSuccess) {
      await _player.play(AssetSource('sounds/success.wav'));
    } else {
      await _player.play(AssetSource('sounds/error.mp3'));
    }
  }
}
