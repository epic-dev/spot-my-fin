/// A single object detection result from the YOLO model.
class Detection {
  final String tag;
  final double confidence;

  /// Normalised bounding-box coordinates (0–1). Null for raw-format outputs
  /// that do not include post-NMS bounding boxes.
  final double? x1;
  final double? y1;
  final double? x2;
  final double? y2;

  const Detection({
    required this.tag,
    required this.confidence,
    this.x1,
    this.y1,
    this.x2,
    this.y2,
  });

  /// Whether this detection carries a usable bounding box.
  bool get hasCoordinates =>
      x1 != null && y1 != null && x2 != null && y2 != null;
}
