import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../models/agent_models.dart';

class VoiceService {
  final FlutterTts _tts = FlutterTts();
  final SpeechToText _stt = SpeechToText();

  bool _ttsInitialized = false;
  bool _sttAvailable = false;
  bool isMuted = false;
  double speechRate = 0.48;

  Future<void> initTts(AppLanguage lang) async {
    if (!_ttsInitialized) {
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      _ttsInitialized = true;
    }
    await _tts.setLanguage(lang.localeCode);
    await _tts.setSpeechRate(speechRate);
  }

  Future<void> speak(String text, AppLanguage lang) async {
    if (isMuted || text.trim().isEmpty) return;
    await initTts(lang);
    await _tts.stop();
    await _tts.speak(text);
  }

  Future<void> stopSpeaking() async {
    await _tts.stop();
  }

  Future<bool> startListening({
    required AppLanguage lang,
    required void Function(String text, bool isFinal) onResult,
    void Function(String status)? onStatus,
  }) async {
    if (!_sttAvailable) {
      _sttAvailable = await _stt.initialize(
        onStatus: onStatus,
      );
    }
    if (!_sttAvailable) return false;

    await stopSpeaking();
    await _stt.listen(
      onResult: (result) {
        onResult(result.recognizedWords, result.finalResult);
      },
      listenOptions: SpeechListenOptions(
        listenMode: ListenMode.dictation,
      ),
      // ignore: deprecated_member_use
      localeId: lang.localeCode,
      // ignore: deprecated_member_use
      listenFor: const Duration(seconds: 45),
      // ignore: deprecated_member_use
      pauseFor: const Duration(seconds: 4),
    );
    return true;
  }

  Future<void> stopListening() async {
    if (_stt.isListening) {
      await _stt.stop();
    }
  }

  bool get isListening => _stt.isListening;
}
