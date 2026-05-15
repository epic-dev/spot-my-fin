import 'dart:typed_data';

/// A single detected and cropped object from the original image.
class CroppedObject {
  final String label;
  final double confidence;
  final Uint8List bytes;

  const CroppedObject({
    required this.label,
    required this.confidence,
    required this.bytes,
  });
}

class AutoCropResult {
  final String originalPath;

  /// All class names detected in the image (above confidence threshold).
  final List<String> detectedObjects;

  /// One entry per detected target object, each independently cropped.
  final List<CroppedObject> crops;

  bool get targetFound => crops.isNotEmpty;

  const AutoCropResult({
    required this.originalPath,
    required this.detectedObjects,
    required this.crops,
  });
}
