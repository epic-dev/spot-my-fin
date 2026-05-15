import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:spot_my_fin/features/image_capture/data/models/model_type.dart';
import 'package:spot_my_fin/models/models.dart';
import 'package:spot_my_fin/features/image_capture/domain/services/model_manager.dart';
import 'package:ultralytics_yolo/ultralytics_yolo.dart';

final yoloSourceProvider = Provider<YoloSource>((ref) {
  final source = YoloSource();
  ref.onDispose(() => source.dispose());
  return source;
});

class YoloSource {
  YOLO? _yolo;

  bool get _isInitialized => _yolo != null;

  /// Loads the YOLO model. Safe to call multiple times —
  /// subsequent calls return immediately if already initialised.
  Future<void> init() async {
    if (_isInitialized) return;

    // iOS: Core ML model bundled via Xcode (name only, no extension).
    // Android: TFLite model from Flutter assets.
    final modelPath = Platform.isIOS
        ? await _getModelPath()
        : 'assets/yolo26n_float32.tflite';

    if (modelPath == null) {
      throw Exception('Model path is null');
    }

    _yolo = YOLO(task: YOLOTask.detect, modelPath: modelPath);

    final isLoaded = await _yolo!.loadModel();
    debugPrint('✅ YOLO model loaded: $isLoaded');
  }

  Future<String?> _getModelPath() async {
    final modelManager = ModelManager();
    final modelPath = await modelManager.getModelPath(ModelType.detect11);
    debugPrint('Model path: $modelPath');
    return modelPath;
  }

  /// Runs inference on [imageFile]. Returns raw detection maps from the native
  /// layer: each map has 'class' (String), 'confidence' (double), 'x', 'y',
  /// 'width', 'height' (pixel coordinates relative to the original image).
  Future<List<Map<String, dynamic>>> detectObjects(File imageFile) async {
    assert(_isInitialized, 'Call init() before detectObjects()');
    try {
      final imageBytes = await imageFile.readAsBytes();
      debugPrint('Image bytes: ${imageBytes.length}');
      final results = await _yolo!.predict(
        imageBytes,
        confidenceThreshold: 0.1,
      );

      //////
      final detections = results['detections'] as List<dynamic>;
      debugPrint('Detections: ${detections.length}');
      for (var detection in detections) {
        final result = YOLOResult.fromMap(detection);
        if (result.keypoints != null) {
          debugPrint('Found ${result.keypoints!.length} keypoints');
          for (int i = 0; i < result.keypoints!.length; i++) {
            final kp = result.keypoints![i];
            final conf = result.keypointConfidences![i];
            debugPrint('Keypoint $i: (${kp.x}, ${kp.y}) confidence: $conf');
          }
        }
      }
      //////

      return List<Map<String, dynamic>>.from(results['boxes'] ?? []);
    } catch (e) {
      debugPrint('Detection error: $e');
      return [];
    }
  }

  /// Releases the YOLO instance. Called automatically via [ref.onDispose].
  void dispose() {
    _yolo = null;
  }
}
