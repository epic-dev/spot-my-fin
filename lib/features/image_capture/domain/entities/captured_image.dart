enum ImageSourceType { camera, gallery }

class CapturedImage {
  final String path;
  final ImageSourceType source;

  CapturedImage({
    required this.path,
    required this.source,
  });
}
