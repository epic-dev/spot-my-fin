import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import '../../../../core/constants.dart';
import '../../data/sources/yolo_source.dart';
import '../entities/detection.dart';
import '../entities/auto_crop_result.dart';

export '../entities/auto_crop_result.dart';

const List<String> targetClasses = ['cup', 'laptop'];

final autoCropServiceProvider = Provider<AutoCropService>(
  (ref) => AutoCropService(ref.watch(yoloSourceProvider)),
);

class AutoCropService {
  final YoloSource _yoloSource;

  AutoCropService(this._yoloSource);

  /// Runs YOLO on [imagePath], crops every detection matching [targetClasses],
  /// and returns them all as individual [CroppedObject] entries.
  Future<AutoCropResult?> detectAndCrop(
    String imagePath, {
    void Function(String message, double progress)? onProgress,
  }) async {
    onProgress?.call('Loading YOLO model...', 0.3);
    await _yoloSource.init();

    final rawBoxes = await _yoloSource.detectObjects(File(imagePath));
    onProgress?.call('Analyzing results...', 0.7);

    debugPrint('🔍 Raw boxes (${rawBoxes.length}):');
    for (final b in rawBoxes) {
      debugPrint('  → $b');
    }

    // Parse all raw boxes into typed Detection objects.
    final List<Detection> detections =
        rawBoxes
            .where(
              (b) => (b['confidence'] as num).toDouble() > kConfidenceThreshold,
            )
            .map((b) {
              // iOS native (0.1.46) keys: 'class' for label, 'x1/y1/x2/y2' pixel coords.
              return Detection(
                tag: b['class'] as String,
                confidence: (b['confidence'] as num).toDouble(),
                x1: (b['x1'] as num).toDouble(),
                y1: (b['y1'] as num).toDouble(),
                x2: (b['x2'] as num).toDouble(),
                y2: (b['y2'] as num).toDouble(),
              );
            })
            .toList()
          ..sort((a, b) => b.confidence.compareTo(a.confidence));

    final allObjects = detections.map((d) => d.tag).toSet().toList();
    debugPrint('✅ Detections: $allObjects');

    final targetDetections =
        // detections.where((d) => targetClasses.contains(d.tag)).toList();
        detections.toList();

    if (targetDetections.isEmpty) {
      debugPrint('⚠️ No targets (${targetClasses.join(", ")}) detected.');
      return AutoCropResult(
        originalPath: imagePath,
        detectedObjects: allObjects,
        crops: const [],
      );
    }

    // Decode once for all crops.
    final imageBytes = await File(imagePath).readAsBytes();
    final decodedImage = img.decodeImage(imageBytes);
    if (decodedImage == null) return null;

    onProgress?.call('Cropping ${targetDetections.length} object(s)...', 0.85);

    final List<CroppedObject> crops = [];
    for (final det in targetDetections) {
      if (!det.hasCoordinates) continue;

      final int cropX = det.x1!.round().clamp(0, decodedImage.width - 1);
      final int cropY = det.y1!.round().clamp(0, decodedImage.height - 1);
      final int cropX2 = det.x2!.round().clamp(0, decodedImage.width);
      final int cropY2 = det.y2!.round().clamp(0, decodedImage.height);
      final int cropW = cropX2 - cropX;
      final int cropH = cropY2 - cropY;

      if (cropW <= 0 || cropH <= 0) {
        debugPrint(
          '⚠️ Skipping ${det.tag}: invalid dimensions ${cropW}x$cropH',
        );
        continue;
      }

      debugPrint(
        '🎯 Cropping ${det.tag} '
        '(${(det.confidence * 100).toStringAsFixed(1)}%) '
        '${cropW}x$cropH',
      );

      final cropped = img.copyCrop(
        decodedImage,
        x: cropX,
        y: cropY,
        width: cropW,
        height: cropH,
      );

      crops.add(
        CroppedObject(
          label: det.tag,
          confidence: det.confidence,
          bytes: img.encodeJpg(cropped, quality: kJpegQuality),
        ),
      );
    }

    debugPrint('✅ Produced ${crops.length} crop(s)');

    return AutoCropResult(
      originalPath: imagePath,
      detectedObjects: allObjects,
      crops: crops,
    );
  }
}
