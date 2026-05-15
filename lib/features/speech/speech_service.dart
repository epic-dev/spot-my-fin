import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:whisper_flutter_new/whisper_flutter_new.dart';

/// Transcribes speech to text.
///
/// Online path: Google Speech-to-Text REST API (Russian, high accuracy).
/// Offline fallback: Whisper `small` model running on-device (Russian).
///
/// Usage:
/// ```dart
/// final svc = SpeechService();
/// await svc.startRecording();
/// // ... user speaks ...
/// final text = await svc.stopAndTranscribe();
/// await svc.dispose();
/// ```
class SpeechService {
  // TODO: replace with real key from Google Cloud Console →
  //       APIs & Services → Credentials → API key
  //       Enable "Cloud Speech-to-Text API" for the project.
  static const String _googleApiKey = 'GOOGLE_API_KEY';

  static const String _googleEndpoint =
      'https://speech.googleapis.com/v1/speech:recognize';

  final AudioRecorder _recorder = AudioRecorder();
  final Dio _dio = Dio();
  String? _currentPath;

  // ── Recording ────────────────────────────────────────────────────────────

  /// Starts recording microphone input to a temporary WAV file (16 kHz mono).
  /// Throws if microphone permission is denied.
  Future<void> startRecording() async {
    final dir = await getTemporaryDirectory();
    _currentPath =
        '${dir.path}/speech_${DateTime.now().millisecondsSinceEpoch}.wav';

    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000,
        numChannels: 1,
      ),
      path: _currentPath!,
    );
    debugPrint('🎙 Recording → $_currentPath');
  }

  /// Stops recording and returns the transcribed text.
  ///
  /// Tries Google Speech first when online; falls back to Whisper on failure
  /// or when offline. Returns an empty string if nothing was recognised.
  Future<String> stopAndTranscribe() async {
    final path = await _recorder.stop();
    if (path == null) throw Exception('Recording produced no file.');
    debugPrint('🎙 Recording stopped: $path');

    final online = await _isOnline();
    debugPrint('🌐 Online: $online');

    if (online) {
      try {
        final text = await _transcribeGoogle(path);
        debugPrint('✅ Google: "$text"');
        return text;
      } catch (e) {
        debugPrint('⚠️ Google failed ($e) — falling back to Whisper');
      }
    }

    final text = await _transcribeWhisper(path);
    debugPrint('✅ Whisper: "$text"');
    return text;
  }

  Future<bool> isRecording() => _recorder.isRecording();

  // ── Google Speech-to-Text ─────────────────────────────────────────────────

  Future<String> _transcribeGoogle(String filePath) async {
    final bytes = await File(filePath).readAsBytes();

    final response = await _dio.post<Map<String, dynamic>>(
      _googleEndpoint,
      queryParameters: {'key': _googleApiKey},
      data: {
        'config': {
          'encoding': 'LINEAR16',
          'sampleRateHertz': 16000,
          'languageCode': 'ru-RU',
          'model': 'latest_long',
        },
        'audio': {'content': base64Encode(bytes)},
      },
    );

    final results =
        (response.data?['results'] as List<dynamic>?) ?? [];
    if (results.isEmpty) return '';

    final alternatives =
        (results.first as Map<String, dynamic>)['alternatives']
            as List<dynamic>?;
    if (alternatives == null || alternatives.isEmpty) return '';

    return (alternatives.first
            as Map<String, dynamic>)['transcript'] as String? ??
        '';
  }

  // ── Whisper ───────────────────────────────────────────────────────────────

  /// First call downloads the model (~460 MB for `small`).
  /// Subsequent calls reuse the cached file.
  Future<String> _transcribeWhisper(String filePath) async {
    final whisper = Whisper(
      // `small` is multilingual — supports Russian natively.
      // Use WhisperModel.base (~140 MB) to trade some accuracy for speed.
      model: WhisperModel.small,
      downloadHost:
          'https://huggingface.co/ggerganov/whisper.cpp/resolve/main',
    );

    final response = await whisper.transcribe(
      transcribeRequest: TranscribeRequest(
        audio: filePath,
        language: 'ru',      // force Russian; omit for auto-detect
        isNoTimestamps: true,
        threads: 4,
        nProcessors: 1,
      ),
    );

    return response.text.trim();
  }

  // ── Connectivity ──────────────────────────────────────────────────────────

  Future<bool> _isOnline() async {
    final results = await Connectivity().checkConnectivity();
    return !results.contains(ConnectivityResult.none);
  }

  // ── Lifecycle ─────────────────────────────────────────────────────────────

  Future<void> dispose() async {
    await _recorder.dispose();
  }
}
