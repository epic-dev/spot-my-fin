import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:dio_smart_retry/dio_smart_retry.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:workmanager/workmanager.dart';
import '../constants.dart';
import '../settings/endpoint_provider.dart';

final uploadRepositoryProvider = Provider<UploadRepository>((ref) {
  final endpoint = ref.watch(endpointProvider);
  return UploadRepository(endpoint.resolvedUrl(fallback: ''));
});

class UploadRepository {
  /// The upload URL is resolved once at construction time and stored here.
  /// When the endpoint provider changes, Riverpod recreates the repository
  /// with the new URL automatically.
  final String _apiUrl;
  final Dio _dio;

  UploadRepository(this._apiUrl) : _dio = Dio() {
    _dio.interceptors.add(
      RetryInterceptor(
        dio: _dio,
        logPrint: debugPrint, // point 14: was `print`
        retries: 3,
        retryDelays: const [
          Duration(seconds: 1),
          Duration(seconds: 2),
          Duration(seconds: 3),
        ],
      ),
    );
  }

  /// Uploads from a file path. On network failure the upload is queued in
  /// Hive and a Workmanager task is scheduled to retry later.
  Future<void> uploadImage(
    String filePath,
    Map<String, dynamic> yoloData,
  ) async {
    debugPrint('Targeting API: $_apiUrl');

    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: 'upload.jpg'),
      'metadata': jsonEncode(yoloData), // point 18: was raw Map
    });

    try {
      await _dio.post(_apiUrl, data: formData);
    } on DioException catch (_) {
      final box = Hive.box(kPendingUploadsBox);
      await box.add({'filePath': filePath, 'metadata': yoloData});

      Workmanager().registerOneOffTask(
        'sync-task-${DateTime.now().millisecondsSinceEpoch}',
        'uploadPendingImages',
        constraints: Constraints(networkType: NetworkType.connected),
      );

      throw Exception('Offline: upload queued for background sync.');
    }
  }

  /// Uploads raw bytes. Does not queue on failure because there is no file
  /// path to store — the caller receives the exception directly.
  Future<void> uploadImageBytes(
    Uint8List imageBytes,
    Map<String, dynamic> yoloData,
  ) async {
    debugPrint('Targeting API: $_apiUrl');

    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(imageBytes, filename: 'upload.jpg'),
      'metadata': jsonEncode(yoloData), // point 18: was raw Map
    });

    try {
      await _dio.post(_apiUrl, data: formData);
    } on DioException catch (e) {
      // No Hive queue here — bytes-only uploads have no file path to persist.
      throw Exception('Upload failed: ${e.message}');
    }
  }
}
