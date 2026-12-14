import 'package:flutter/foundation.dart';
import '../services/tts_service.dart';

/// Provider wrapper around TtsService for use via Provider package.
class TtsProvider extends ChangeNotifier {
  final TtsService _service = TtsService();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    await _service.initialize();
    _initialized = true;
    notifyListeners();
  }

  bool get isAvailable => _service.isAvailable;
  double get speechRate => _service.speechRate;
  String? get selectedVoiceName => _service.selectedVoice?['name'];

  Future<void> speak(String text, {bool slow = false}) async {
    if (!_initialized) await initialize();
    await _service.speak(text, slow: slow);
  }

  Future<void> stop() => _service.stop();

  void setSpeechRate(double rate) {
    _service.setSpeechRate(rate);
    notifyListeners();
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }
}
