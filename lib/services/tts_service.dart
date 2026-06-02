import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  final FlutterTts _tts = FlutterTts();
  bool _speaking = false;
  double _speechRate = 0.52;

  Future<void> init() async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(_speechRate);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
    _tts.setStartHandler(() => _speaking = true);
    _tts.setCompletionHandler(() => _speaking = false);
    _tts.setCancelHandler(() => _speaking = false);
  }

  // Speaks immediately, interrupting any current speech if [interrupt] is true.
  Future<void> speak(String text, {bool interrupt = false}) async {
    if (text.isEmpty) return;
    if (interrupt) await _tts.stop();
    if (!_speaking || interrupt) {
      await _tts.speak(text);
    }
  }

  Future<void> stop() async {
    await _tts.stop();
    _speaking = false;
  }

  Future<void> setSpeechRate(double rate) async {
    _speechRate = rate;
    await _tts.setSpeechRate(rate);
  }

  double get speechRate => _speechRate;
}
