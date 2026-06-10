import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class VoiceSosService {
  final SpeechToText _speechToText = SpeechToText();
  final _sosTriggerController = StreamController<String>.broadcast();
  
  bool _isListening = false;
  bool _isInitialized = false;
  
  // The stream that main.dart listens to for trigger events
  Stream<String> get onVoiceTriggerDetected => _sosTriggerController.stream;

  // Keywords that will instantly trigger the SOS
  final List<String> triggerPhrases = [
    'help me',
    'security',
    'campulse help',
    'emergency',
    'save me'
  ];

  Future<void> initialize() async {
    final status = await Permission.microphone.request();
    if (status != PermissionStatus.granted) {
      debugPrint('[VOICE SOS] Microphone permission denied');
      return;
    }

    _isInitialized = await _speechToText.initialize(
      onError: (error) {
        debugPrint('[VOICE SOS] Error: ${error.errorMsg}');
        // Restart listening if it errors out (e.g. timeout of silence)
        if (_isListening) _startListeningInternal();
      },
      onStatus: (status) {
        debugPrint('[VOICE SOS] Status: $status');
        if (status == 'notListening' && _isListening) {
          // Continuous listening loop: automatically resume listening
          _startListeningInternal();
        }
      },
    );
    
    debugPrint('[VOICE SOS] Initialized: $_isInitialized');
  }

  void startVoiceShield() {
    if (!_isInitialized) return;
    _isListening = true;
    _startListeningInternal();
  }

  void stopVoiceShield() {
    _isListening = false;
    _speechToText.stop();
  }

  String _latestTranscription = '';
  String get latestTranscription => _latestTranscription;

  void startTranscription() {
    _latestTranscription = '';
    if (!_isInitialized) return;
    _speechToText.listen(
      onResult: (result) {
        _latestTranscription = result.recognizedWords;
        debugPrint('[VOICE SOS] Transcribed: $_latestTranscription');
      },
      listenFor: const Duration(seconds: 15),
      partialResults: true,
    );
  }

  void stopTranscription() {
    _speechToText.stop();
  }

  void _startListeningInternal() async {
    if (!_isListening || !_isInitialized) return;
    
    // Only start if not already actively listening
    if (!_speechToText.isListening) {
      await _speechToText.listen(
        onResult: (result) {
          final recognizedWords = result.recognizedWords.toLowerCase();
          debugPrint('[VOICE SOS] Heard: $recognizedWords');
          
          for (final phrase in triggerPhrases) {
            if (recognizedWords.contains(phrase)) {
              debugPrint('[VOICE SOS] 🔥 TRIGGER PHRASE DETECTED: $phrase');
              _sosTriggerController.add(phrase);
              stopVoiceShield(); // Stop listening after triggering to prevent loop
              break;
            }
          }
        },
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 5),
        partialResults: true,
        cancelOnError: true,
      );
    }
  }
}

// Riverpod Provider for easy injection
final voiceSosServiceProvider = Provider<VoiceSosService>((ref) {
  return VoiceSosService();
});
